BEGIN;

CREATE INDEX delivery_coupon_uses_coupon_idx ON private.delivery_coupon_uses (coupon_id);

CREATE FUNCTION private.require_unused_delivery_coupon(
  p_coupon_id uuid, p_expected_updated_at timestamptz
) RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE last_update timestamptz;
BEGIN
  SELECT c.updated_at INTO last_update
  FROM private.delivery_coupons c WHERE c.id = p_coupon_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'COUPON_NOT_FOUND' USING ERRCODE = 'PT404';
  END IF;
  IF EXISTS (SELECT 1 FROM private.delivery_coupon_uses WHERE coupon_id = p_coupon_id) THEN
    RAISE EXCEPTION 'COUPON_HAS_USAGE_HISTORY' USING ERRCODE = 'PT409';
  END IF;
  IF last_update IS DISTINCT FROM p_expected_updated_at THEN
    RAISE EXCEPTION 'COUPON_CHANGED' USING ERRCODE = 'PT409';
  END IF;
END;
$$;

CREATE FUNCTION public.update_delivery_coupon(
  p_coupon_id uuid, p_expected_updated_at timestamptz,
  p_code text, p_discount_type text, p_discount_value integer,
  p_maximum_discount integer, p_minimum_delivery_fee integer, p_audience text,
  p_starts_at timestamptz, p_ends_at timestamptz,
  p_total_limit integer, p_per_customer_limit integer
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE actor uuid := private.require_delivery_coupon_admin();
BEGIN
  PERFORM private.require_unused_delivery_coupon(p_coupon_id, p_expected_updated_at);
  UPDATE private.delivery_coupons SET
    code = upper(btrim(p_code)), discount_type = p_discount_type,
    discount_value = p_discount_value, maximum_discount = p_maximum_discount,
    minimum_delivery_fee = p_minimum_delivery_fee, audience = p_audience,
    starts_at = p_starts_at, ends_at = p_ends_at, total_limit = p_total_limit,
    per_customer_limit = p_per_customer_limit,
    updated_by = actor, updated_at = clock_timestamp()
  WHERE id = p_coupon_id;
END;
$$;

CREATE FUNCTION public.delete_delivery_coupon(
  p_coupon_id uuid, p_expected_updated_at timestamptz
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  PERFORM private.require_delivery_coupon_admin();
  PERFORM private.require_unused_delivery_coupon(p_coupon_id, p_expected_updated_at);
  DELETE FROM private.delivery_coupons WHERE id = p_coupon_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.list_delivery_coupons(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  PERFORM private.require_delivery_coupon_admin();
  RETURN COALESCE((
    SELECT jsonb_agg(to_jsonb(c) || to_jsonb(totals) || jsonb_build_object(
      'has_usage_history', EXISTS (SELECT 1 FROM private.delivery_coupon_uses WHERE coupon_id = c.id)
    ) ORDER BY c.created_at DESC, c.id DESC)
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

REVOKE ALL ON FUNCTION private.require_unused_delivery_coupon(uuid, timestamptz)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.update_delivery_coupon(uuid, timestamptz, text, text, integer, integer, integer, text, timestamptz, timestamptz, integer, integer),
  public.delete_delivery_coupon(uuid, timestamptz) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.update_delivery_coupon(uuid, timestamptz, text, text, integer, integer, integer, text, timestamptz, timestamptz, integer, integer),
  public.delete_delivery_coupon(uuid, timestamptz) TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;
