BEGIN;

CREATE TABLE private.delivery_coupons (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE CHECK (code ~ '^[A-Z0-9][A-Z0-9_-]{2,31}$'),
  discount_type text NOT NULL CHECK (discount_type IN ('fixed', 'percent')),
  discount_value integer NOT NULL CHECK (discount_value BETWEEN 1 AND 10000000),
  maximum_discount integer CHECK (maximum_discount BETWEEN 1 AND 10000000),
  minimum_delivery_fee integer NOT NULL CHECK (minimum_delivery_fee BETWEEN 0 AND 10000000),
  audience text NOT NULL CHECK (audience IN ('all', 'individual', 'business')),
  starts_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL,
  total_limit integer NOT NULL CHECK (total_limit BETWEEN 1 AND 1000000),
  per_customer_limit integer NOT NULL,
  enabled boolean NOT NULL DEFAULT true,
  created_by uuid NOT NULL REFERENCES public.users(id),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  updated_by uuid NOT NULL REFERENCES public.users(id),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (starts_at < ends_at),
  CHECK (per_customer_limit BETWEEN 1 AND total_limit),
  CHECK (
    (discount_type = 'fixed' AND maximum_discount IS NULL) OR
    (discount_type = 'percent' AND discount_value <= 100 AND maximum_discount IS NOT NULL)
  )
);

-- A payment can hold a campaign slot before an order exists. Order status and
-- money stay in their own tables, while this row accounts for the campaign.
CREATE TABLE private.delivery_coupon_uses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  coupon_id uuid NOT NULL REFERENCES private.delivery_coupons(id),
  beneficiary_id uuid NOT NULL REFERENCES public.users(id),
  order_id uuid UNIQUE REFERENCES public.orders(id),
  payment_session_id uuid UNIQUE REFERENCES public.order_payment_sessions(id)
    DEFERRABLE INITIALLY DEFERRED,
  discount_amount integer NOT NULL CHECK (discount_amount > 0),
  status text NOT NULL CHECK (status IN ('reserved', 'used', 'released')),
  expires_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  released_at timestamptz,
  CHECK (order_id IS NOT NULL OR payment_session_id IS NOT NULL),
  CHECK (status <> 'reserved' OR (expires_at IS NOT NULL AND payment_session_id IS NOT NULL)),
  CHECK (status <> 'used' OR order_id IS NOT NULL),
  CHECK ((status = 'released') = (released_at IS NOT NULL))
);

CREATE INDEX delivery_coupon_uses_quota_idx ON private.delivery_coupon_uses
  (coupon_id, beneficiary_id, status, expires_at) INCLUDE (discount_amount)
  WHERE status IN ('reserved', 'used');
CREATE INDEX delivery_coupon_uses_beneficiary_idx ON private.delivery_coupon_uses (beneficiary_id);
CREATE INDEX delivery_coupons_created_by_idx ON private.delivery_coupons (created_by);
CREATE INDEX delivery_coupons_updated_by_idx ON private.delivery_coupons (updated_by);

ALTER TABLE private.delivery_coupons ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.delivery_coupon_uses ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE private.delivery_coupons, private.delivery_coupon_uses
  FROM PUBLIC, anon, authenticated, service_role;

CREATE FUNCTION private.require_delivery_coupon_admin() RETURNS uuid
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE actor uuid := auth.uid();
BEGIN
  IF actor IS NULL OR NOT private.account_enabled(actor)
     OR NOT EXISTS (SELECT 1 FROM public.users WHERE id = actor AND role = 'admin') THEN
    RAISE EXCEPTION 'ADMIN_ROLE_REQUIRED' USING ERRCODE = '42501';
  END IF;
  RETURN actor;
END;
$$;

CREATE FUNCTION private.check_delivery_coupon(
  p_code text,
  p_beneficiary_id uuid,
  p_delivery_fee integer,
  p_lock boolean
) RETURNS jsonb
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  coupon private.delivery_coupons;
  eligible_audience text;
  check_time timestamptz;
  total_uses integer;
  beneficiary_uses integer;
  discount integer;
  normalized_code text := upper(btrim(p_code));
BEGIN
  IF p_lock THEN
    PERFORM 1 FROM private.delivery_coupons WHERE code = normalized_code FOR UPDATE;
  END IF;

  SELECT * INTO coupon FROM private.delivery_coupons WHERE code = normalized_code;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUPON_NOT_FOUND' USING ERRCODE = '22023'; END IF;

  check_time := clock_timestamp();
  IF NOT coupon.enabled THEN RAISE EXCEPTION 'COUPON_PAUSED' USING ERRCODE = '22023'; END IF;
  IF check_time < coupon.starts_at THEN RAISE EXCEPTION 'COUPON_NOT_STARTED' USING ERRCODE = '22023'; END IF;
  IF check_time >= coupon.ends_at THEN RAISE EXCEPTION 'COUPON_EXPIRED' USING ERRCODE = '22023'; END IF;

  SELECT CASE WHEN customer_type = 'business' THEN 'business' ELSE 'individual' END
    INTO eligible_audience FROM public.users WHERE id = p_beneficiary_id AND role = 'customer';
  IF eligible_audience IS NULL OR coupon.audience NOT IN ('all', eligible_audience) THEN
    RAISE EXCEPTION 'COUPON_AUDIENCE_MISMATCH' USING ERRCODE = '22023';
  END IF;
  IF p_delivery_fee IS NULL OR p_delivery_fee NOT BETWEEN 1 AND 10000000 THEN
    RAISE EXCEPTION 'ORDER_PRICE_INVALID' USING ERRCODE = '22023';
  END IF;
  IF p_delivery_fee < coupon.minimum_delivery_fee THEN
    RAISE EXCEPTION 'COUPON_MINIMUM_FEE' USING ERRCODE = '22023',
      DETAIL = coupon.minimum_delivery_fee::text;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE beneficiary_id = p_beneficiary_id)
    INTO total_uses, beneficiary_uses
    FROM private.delivery_coupon_uses
    WHERE coupon_id = coupon.id
      AND status IN ('reserved', 'used')
      AND (status = 'used' OR expires_at > check_time);
  IF total_uses >= coupon.total_limit THEN RAISE EXCEPTION 'COUPON_EXHAUSTED' USING ERRCODE = '22023'; END IF;
  IF beneficiary_uses >= coupon.per_customer_limit THEN RAISE EXCEPTION 'COUPON_CUSTOMER_LIMIT' USING ERRCODE = '22023'; END IF;

  discount := LEAST(p_delivery_fee, CASE
    WHEN coupon.discount_type = 'fixed' THEN coupon.discount_value
    ELSE LEAST(round(p_delivery_fee * (coupon.discount_value::numeric / 100))::integer, coupon.maximum_discount)
  END);
  IF discount < 1 THEN RAISE EXCEPTION 'COUPON_ZERO_DISCOUNT' USING ERRCODE = '22023'; END IF;
  RETURN jsonb_build_object('coupon_id', coupon.id, 'code', coupon.code, 'discount_amount', discount);
END;
$$;

CREATE FUNCTION public.quote_delivery_coupon(p_code text, p_delivery_fee integer)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE actor uuid := auth.uid();
BEGIN
  IF actor IS NULL OR NOT private.account_enabled(actor)
     OR NOT EXISTS (SELECT 1 FROM public.users WHERE id = actor AND role = 'customer') THEN
    RAISE EXCEPTION 'CUSTOMER_ROLE_REQUIRED' USING ERRCODE = '42501';
  END IF;
  RETURN private.check_delivery_coupon(
    p_code, COALESCE(private.business_owner(actor), actor), p_delivery_fee, false
  ) - 'coupon_id';
END;
$$;

CREATE FUNCTION public.create_delivery_coupon(
  p_code text, p_discount_type text, p_discount_value integer,
  p_maximum_discount integer, p_minimum_delivery_fee integer, p_audience text,
  p_starts_at timestamptz, p_ends_at timestamptz, p_total_limit integer,
  p_per_customer_limit integer
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE actor uuid := private.require_delivery_coupon_admin(); coupon_id uuid;
BEGIN
  INSERT INTO private.delivery_coupons (
    code, discount_type, discount_value, maximum_discount, minimum_delivery_fee,
    audience, starts_at, ends_at, total_limit, per_customer_limit, created_by, updated_by
  ) VALUES (
    upper(btrim(p_code)), p_discount_type, p_discount_value, p_maximum_discount,
    p_minimum_delivery_fee, p_audience, p_starts_at, p_ends_at,
    p_total_limit, p_per_customer_limit, actor, actor
  ) RETURNING id INTO coupon_id;
  RETURN coupon_id;
END;
$$;

CREATE FUNCTION public.set_delivery_coupon_enabled(p_coupon_id uuid, p_enabled boolean)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE actor uuid := private.require_delivery_coupon_admin();
BEGIN
  UPDATE private.delivery_coupons SET enabled = p_enabled,
    updated_by = actor, updated_at = clock_timestamp() WHERE id = p_coupon_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUPON_NOT_FOUND' USING ERRCODE = '22023'; END IF;
END;
$$;

CREATE FUNCTION public.list_delivery_coupons(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  PERFORM private.require_delivery_coupon_admin();
  RETURN COALESCE((
    SELECT jsonb_agg(to_jsonb(c) || to_jsonb(totals) ORDER BY c.created_at DESC, c.id DESC)
    FROM (
      SELECT * FROM private.delivery_coupons ORDER BY created_at DESC, id DESC
      LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1),100) OFFSET GREATEST(COALESCE(p_offset, 0),0)
    ) c
    CROSS JOIN LATERAL (
      SELECT count(*) FILTER (WHERE status = 'used') AS used_count,
             count(*) FILTER (WHERE status = 'reserved' AND expires_at > statement_timestamp()) AS reserved_count,
             COALESCE(sum(discount_amount) FILTER (WHERE status = 'used'), 0) AS discount_total
      FROM private.delivery_coupon_uses WHERE coupon_id = c.id AND status IN ('used', 'reserved')
    ) totals
  ), '[]'::jsonb);
END;
$$;

REVOKE ALL ON FUNCTION private.require_delivery_coupon_admin(),
  private.check_delivery_coupon(text, uuid, integer, boolean)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.quote_delivery_coupon(text, integer),
  public.create_delivery_coupon(text, text, integer, integer, integer, text, timestamptz, timestamptz, integer, integer),
  public.set_delivery_coupon_enabled(uuid, boolean), public.list_delivery_coupons(integer, integer)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.quote_delivery_coupon(text, integer),
  public.create_delivery_coupon(text, text, integer, integer, integer, text, timestamptz, timestamptz, integer, integer),
  public.set_delivery_coupon_enabled(uuid, boolean), public.list_delivery_coupons(integer, integer)
  TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;
