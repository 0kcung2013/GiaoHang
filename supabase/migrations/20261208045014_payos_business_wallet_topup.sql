BEGIN;

-- Use the existing wallet ledger and shared payOS order-code sequence.
ALTER TABLE public.customer_wallet_transactions
  DROP CONSTRAINT customer_wallet_payment_reference,
  ADD CONSTRAINT customer_wallet_payment_reference CHECK (
    order_id IS NOT NULL OR payment_session_id IS NOT NULL
      OR transaction_type = 'payos_topup'
  ),
  DROP CONSTRAINT customer_wallet_transactions_transaction_type_check,
  ADD CONSTRAINT customer_wallet_transactions_transaction_type_check CHECK (
    transaction_type IN ('delivery_credit', 'failed_delivery_credit', 'risk_credit',
      'adjustment_credit', 'adjustment_debit', 'delivery_fee_payment',
      'delivery_fee_refund', 'payos_topup')
  ),
  DROP CONSTRAINT customer_wallet_transactions_status_check,
  ADD CONSTRAINT customer_wallet_transactions_status_check CHECK (
    status IN ('completed', 'reversed')
      OR (status = 'pending' AND transaction_type = 'payos_topup')
  ),
  ADD CONSTRAINT customer_wallet_payos_topup_check CHECK (
    transaction_type <> 'payos_topup' OR (
      order_id IS NULL AND payment_session_id IS NULL AND risk_report_id IS NULL
      AND (
        (status = 'pending' AND available_delta = 0 AND NOT (metadata ? 'business_owner_id'))
        OR (status = 'completed' AND available_delta = amount
          AND metadata->>'business_owner_id' IS NOT DISTINCT FROM customer_id::text
          AND metadata->>'payos_payment_link_id' IS NOT NULL)
      )
    )
  );

CREATE FUNCTION private.create_payos_business_wallet_topup(p_owner_id uuid, p_amount bigint)
RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_code bigint;
  v_settings jsonb;
BEGIN
  IF p_owner_id IS NULL OR private.business_owner(p_owner_id) IS DISTINCT FROM p_owner_id THEN
    RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE = '42501';
  END IF;
  v_settings := private.current_business_settings();
  IF p_amount IS NULL OR p_amount NOT BETWEEN
    private.business_number(v_settings, 'topup_min') AND
    private.business_number(v_settings, 'topup_max') THEN
    RAISE EXCEPTION 'TOPUP_AMOUNT_INVALID' USING ERRCODE = '22023';
  END IF;
  v_code := nextval('private.payos_wallet_order_code'::regclass);
  INSERT INTO public.customer_wallet_transactions
    (customer_id, transaction_type, status, amount, available_delta, idempotency_key, metadata)
  VALUES
    (p_owner_id, 'payos_topup', 'pending', p_amount, 0, 'payos-business-topup:' || v_code,
      jsonb_build_object('provider', 'payos', 'provider_txn_ref', v_code::text));
  RETURN v_code;
END;
$$;

CREATE FUNCTION private.complete_payos_business_wallet_topup(
  p_order_code bigint, p_link_id text, p_amount bigint
) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_topup public.customer_wallet_transactions%ROWTYPE;
  v_balance bigint;
BEGIN
  SELECT * INTO v_topup FROM public.customer_wallet_transactions
    WHERE idempotency_key = 'payos-business-topup:' || p_order_code
      AND transaction_type = 'payos_topup'
    FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'TOPUP_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;
  IF nullif(p_link_id, '') IS NULL OR
    v_topup.metadata->>'payos_payment_link_id' IS DISTINCT FROM p_link_id OR
    v_topup.amount IS DISTINCT FROM p_amount THEN
    RAISE EXCEPTION 'TOPUP_PAYMENT_MISMATCH' USING ERRCODE = '22023';
  END IF;
  IF v_topup.status = 'completed' THEN RETURN false; END IF;
  IF v_topup.status <> 'pending' THEN
    RAISE EXCEPTION 'TOPUP_NOT_PENDING' USING ERRCODE = '22023';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('customer-wallet:' || v_topup.customer_id::text, 0));
  SELECT coalesce(sum(available_delta), 0) INTO v_balance
  FROM public.customer_wallet_transactions
  WHERE customer_id = v_topup.customer_id AND status = 'completed';

  -- Add the owner snapshot when crediting. The existing business audit trigger
  -- records the transition and prevents further edits to the credited entry.
  UPDATE public.customer_wallet_transactions
  SET status = 'completed', available_delta = v_topup.amount,
      completed_at = clock_timestamp(),
      metadata = metadata || jsonb_build_object(
        'business_owner_id', v_topup.customer_id,
        'balance_before', v_balance,
        'balance_after', v_balance + v_topup.amount)
  WHERE id = v_topup.id;
  RETURN true;
END;
$$;

CREATE FUNCTION public.create_payos_business_wallet_topup(p_owner_id uuid, p_amount bigint)
RETURNS bigint LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.create_payos_business_wallet_topup(p_owner_id, p_amount);
$$;

CREATE FUNCTION public.complete_payos_business_wallet_topup(
  p_order_code bigint, p_link_id text, p_amount bigint
) RETURNS boolean LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.complete_payos_business_wallet_topup(p_order_code, p_link_id, p_amount);
$$;

REVOKE ALL ON FUNCTION private.create_payos_business_wallet_topup(uuid, bigint),
  private.complete_payos_business_wallet_topup(bigint, text, bigint),
  public.create_payos_business_wallet_topup(uuid, bigint),
  public.complete_payos_business_wallet_topup(bigint, text, bigint)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.create_payos_business_wallet_topup(uuid, bigint),
  private.complete_payos_business_wallet_topup(bigint, text, bigint),
  public.create_payos_business_wallet_topup(uuid, bigint),
  public.complete_payos_business_wallet_topup(bigint, text, bigint)
  TO service_role;

CREATE OR REPLACE FUNCTION public.get_customer_wallet_summary()
RETURNS TABLE(available_balance bigint, total_received bigint)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_customer_id uuid := auth.uid();
BEGIN
  IF v_customer_id IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = v_customer_id AND role = 'customer') THEN
    RAISE EXCEPTION 'CUSTOMER_ROLE_REQUIRED';
  END IF;
  RETURN QUERY SELECT
    coalesce(sum(tx.available_delta) FILTER (WHERE tx.status = 'completed'), 0)::bigint,
    coalesce(sum(tx.amount) FILTER (WHERE tx.status = 'completed' AND tx.available_delta > 0
      AND tx.transaction_type NOT IN ('delivery_fee_refund', 'payos_topup')), 0)::bigint
  FROM public.customer_wallet_transactions tx WHERE tx.customer_id = v_customer_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_customer_wallet_transactions(p_limit integer DEFAULT 30)
RETURNS SETOF public.customer_wallet_transactions
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_customer_id uuid := auth.uid();
BEGIN
  IF v_customer_id IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 THEN
    RAISE EXCEPTION 'WALLET_TRANSACTION_LIMIT_INVALID';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = v_customer_id AND role = 'customer') THEN
    RAISE EXCEPTION 'CUSTOMER_ROLE_REQUIRED';
  END IF;
  RETURN QUERY SELECT tx.* FROM public.customer_wallet_transactions tx
  WHERE tx.customer_id = v_customer_id AND tx.status <> 'pending'
  ORDER BY tx.created_at DESC LIMIT p_limit;
END;
$$;

CREATE OR REPLACE FUNCTION private.get_business_portal_records(
  p_kind text, p_start timestamptz, p_end timestamptz, p_query text,
  p_type text, p_order_id uuid, p_offset integer
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_query text := btrim(private.business_portal_fold(p_query));
  v_rows jsonb;
BEGIN
  IF v_actor IS NULL OR private.business_owner(v_actor) IS DISTINCT FROM v_actor THEN
    RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE = '42501';
  END IF;
  IF p_start IS NULL OR p_end IS NULL OR p_end <= p_start
    OR p_end - p_start > interval '366 days' OR p_offset IS NULL
    OR p_offset NOT BETWEEN 0 AND 100000 OR length(coalesce(p_query, '')) > 100 THEN
    RAISE EXCEPTION 'BUSINESS_RANGE_INVALID' USING ERRCODE = '22023';
  END IF;
  IF p_order_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.orders WHERE id = p_order_id AND business_owner_id = v_actor
  ) THEN
    RETURN jsonb_build_object('rows', '[]'::jsonb, 'has_more', false);
  END IF;

  IF p_kind = 'transactions' THEN
    SELECT coalesce(jsonb_agg(row ORDER BY created_at DESC, id DESC), '[]'::jsonb)
    INTO v_rows FROM (
      SELECT t.id, t.created_at, to_jsonb(t) || jsonb_build_object(
        'tracking_code', o.tracking_code, 'creator_name', u.full_name
      ) AS row
      FROM public.customer_wallet_transactions t
      LEFT JOIN public.orders o ON o.id = t.order_id
      LEFT JOIN public.users u ON u.id = o.created_by_user_id
      WHERE t.customer_id = v_actor
        AND (o.business_owner_id = v_actor OR
          (t.order_id IS NULL AND t.metadata->>'business_owner_id' = v_actor::text))
        AND t.created_at >= p_start AND t.created_at < p_end
        AND (p_type IS NULL OR t.transaction_type = p_type)
        AND (p_order_id IS NULL OR t.order_id = p_order_id)
        AND (v_query = '' OR NOT EXISTS (
          SELECT 1 FROM regexp_split_to_table(v_query, ' ') AS terms(term)
          WHERE strpos(private.business_portal_fold(concat_ws(' ',
            t.id, t.order_id, t.payment_session_id, o.tracking_code,
            t.metadata->>'provider_txn_ref',
            u.full_name, t.transaction_type,
            CASE t.transaction_type
              WHEN 'delivery_credit' THEN 'COD ghi có vào ví'
              WHEN 'delivery_fee_payment' THEN 'Thanh toán phí giao hàng'
              WHEN 'delivery_fee_refund' THEN 'Hoàn phí giao hàng'
              WHEN 'payos_topup' THEN 'Nạp ví qua payOS'
              ELSE 'Biến động ví doanh nghiệp' END)), term) = 0
        ))
      ORDER BY t.created_at DESC, t.id DESC LIMIT 51 OFFSET p_offset
    ) page;
  ELSIF p_kind = 'audit' THEN
    SELECT coalesce(jsonb_agg(row ORDER BY created_at DESC, id DESC), '[]'::jsonb)
    INTO v_rows FROM (
      SELECT a.id, a.created_at, to_jsonb(a) ||
        jsonb_build_object('tracking_code', o.tracking_code) AS row
      FROM public.business_audit_events a
      LEFT JOIN public.orders o ON o.id = a.order_id AND o.business_owner_id = v_actor
      WHERE a.owner_id = v_actor AND a.created_at >= p_start AND a.created_at < p_end
        AND (p_order_id IS NULL OR a.order_id = p_order_id)
        AND (v_query = '' OR NOT EXISTS (
          SELECT 1 FROM regexp_split_to_table(v_query, ' ') AS terms(term)
          WHERE strpos(private.business_portal_fold(concat_ws(' ',
            a.id, a.order_id, a.transaction_id, o.tracking_code,
            a.actor_name, a.details->>'email', a.event_type,
            CASE a.event_type
              WHEN 'order_created' THEN 'Tạo đơn doanh nghiệp'
              WHEN 'payment_failed' THEN 'Thanh toán chưa thành công'
              WHEN 'membership_invite' THEN 'Mời nhân viên'
              WHEN 'membership_accept' THEN 'Tham gia doanh nghiệp'
              WHEN 'membership_decline' THEN 'Từ chối lời mời'
              WHEN 'membership_revoke' THEN 'Thu hồi thành viên'
              WHEN 'wallet_entry' THEN 'Ghi nhận giao dịch'
              WHEN 'wallet_state_changed' THEN 'Cập nhật giao dịch'
              ELSE 'Sự kiện doanh nghiệp' END)), term) = 0
        ))
      ORDER BY a.created_at DESC, a.id DESC LIMIT 51 OFFSET p_offset
    ) page;
  ELSE
    RAISE EXCEPTION 'BUSINESS_ACTIVITY_INVALID' USING ERRCODE = '22023';
  END IF;
  RETURN jsonb_build_object('rows', v_rows, 'has_more', jsonb_array_length(v_rows) > 50);
END;
$$;

COMMIT;
