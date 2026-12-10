CREATE INDEX driver_wallet_platform_fee_report_idx
  ON public.driver_wallet_transactions ((COALESCE(completed_at, created_at)))
  WHERE status = 'completed' AND transaction_type IN
    ('platform_fee_capture', 'customer_platform_fee_capture',
     'prepaid_earning', 'return_delivery_earning');

CREATE INDEX customer_wallet_platform_fee_report_idx
  ON public.customer_wallet_transactions (created_at)
  WHERE status = 'completed' AND order_id IS NOT NULL
    AND transaction_type IN ('delivery_fee_payment', 'delivery_fee_refund');

CREATE INDEX order_payment_sessions_platform_fee_report_idx
  ON public.order_payment_sessions (paid_at)
  WHERE order_id IS NOT NULL AND status IN ('paid', 'refunded');

CREATE FUNCTION private.admin_platform_fee_report(
  p_start date, p_end date, p_kind text, p_offset integer
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $fn$
DECLARE
  v_from timestamptz;
  v_to timestamptz;
  v_result jsonb;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.users WHERE id = auth.uid() AND role = 'admin'
  ) THEN
    RAISE EXCEPTION 'ADMIN_REQUIRED' USING ERRCODE = '42501';
  END IF;
  IF p_start IS NULL OR p_end IS NULL OR NOT isfinite(p_start)
    OR NOT isfinite(p_end) OR p_start > p_end
    OR p_kind IS NULL OR p_kind NOT IN ('all', 'customer', 'driver', 'refund', 'outstanding')
    OR p_offset IS NULL OR p_offset < 0 THEN
    RAISE EXCEPTION 'PLATFORM_FEE_REPORT_FILTER_INVALID' USING ERRCODE = '22023';
  END IF;
  v_from := p_start::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh';
  v_to := (p_end + 1)::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh';

  WITH driver_events AS MATERIALIZED (
    SELECT t.id, t.order_id, t.driver_id, t.transaction_type, t.amount,
      COALESCE(t.completed_at, t.created_at) AS occurred_at,
      o.tracking_code, o.payment_method::text AS payment_method,
      o.platform_fee_amount
    FROM public.driver_wallet_transactions t
    JOIN public.orders o ON o.id = t.order_id
    WHERE t.status = 'completed'
      AND t.transaction_type IN ('platform_fee_capture', 'customer_platform_fee_capture',
        'prepaid_earning', 'return_delivery_earning')
      AND COALESCE(t.completed_at, t.created_at) >= v_from
      AND COALESCE(t.completed_at, t.created_at) < v_to
      AND o.business_policy->>'platform_fee_version' = '1'
  ), cash_drivers AS (
    SELECT DISTINCT driver_id
    FROM driver_events
    WHERE transaction_type IN ('platform_fee_capture', 'customer_platform_fee_capture')
  ), wallet_balance AS (
    SELECT t.id, t.driver_id, t.available_delta, t.created_at,
      COALESCE(t.completed_at, t.created_at) AS occurred_at,
      sum(t.available_delta) OVER (
        PARTITION BY t.driver_id
        ORDER BY COALESCE(t.completed_at, t.created_at), t.created_at, t.id
        ROWS UNBOUNDED PRECEDING
      ) AS balance
    FROM cash_drivers d
    JOIN public.driver_wallet_transactions t ON t.driver_id = d.driver_id
    WHERE t.status = 'completed' AND t.available_delta <> 0
  ), wallet_debt AS (
    SELECT *, greatest(0, -balance) AS debt_after,
      greatest(0, available_delta - balance) AS debt_before
    FROM wallet_balance
  ), wallet_repayments AS (
    -- Estimate FIFO only for reporting. A reduction in negative balance pays
    -- down older debt before it can reduce the shortfall from this fee.
    SELECT id, debt_after, debt_before,
      COALESCE(sum(greatest(0, debt_before - debt_after)) OVER (
        PARTITION BY driver_id ORDER BY occurred_at, created_at, id
        ROWS BETWEEN 1 FOLLOWING AND UNBOUNDED FOLLOWING
      ), 0) AS later_repayments
    FROM wallet_debt
  ), events AS (
    SELECT 'driver_wallet'::text AS source, t.id, t.order_id, t.tracking_code,
      t.occurred_at, t.transaction_type AS event_type,
      CASE WHEN t.transaction_type = 'customer_platform_fee_capture' THEN 'customer'
        ELSE 'driver' END AS kind,
      CASE WHEN t.transaction_type IN ('platform_fee_capture', 'customer_platform_fee_capture')
        THEN 'cash' ELSE t.payment_method END AS payment_method,
      CASE WHEN t.transaction_type IN ('platform_fee_capture', 'customer_platform_fee_capture')
        THEN t.amount ELSE t.platform_fee_amount END AS amount,
      COALESCE(greatest(0, least(w.debt_after - w.debt_before,
        w.debt_after - w.later_repayments)), 0)::bigint AS outstanding
    FROM driver_events t
    LEFT JOIN wallet_repayments w ON w.id = t.id
      AND t.transaction_type IN ('platform_fee_capture', 'customer_platform_fee_capture')
    UNION ALL
    SELECT 'customer_wallet', t.id, t.order_id, o.tracking_code,
      t.created_at, t.transaction_type,
      CASE WHEN t.transaction_type = 'delivery_fee_refund' THEN 'refund' ELSE 'customer' END,
      CASE WHEN t.transaction_type = 'delivery_fee_payment' OR t.metadata ? 'payment_id'
        THEN 'wallet' ELSE COALESCE(t.metadata->>'payment_method', o.payment_method::text) END,
      least(t.amount, o.customer_platform_fee_amount), 0
    FROM public.customer_wallet_transactions t
    JOIN public.orders o ON o.id = t.order_id
    WHERE t.status = 'completed' AND t.order_id IS NOT NULL
      AND t.transaction_type IN ('delivery_fee_payment', 'delivery_fee_refund')
      AND t.created_at >= v_from AND t.created_at < v_to
      AND o.business_policy->>'platform_fee_version' = '1'
    UNION ALL
    -- A linked refunded VNPAY session still represents the original charge.
    -- The separate wallet refund is reported in its own period.
    SELECT 'vnpay', s.id, s.order_id, o.tracking_code, s.paid_at,
      'vnpay_payment', 'customer', 'vnpay', o.customer_platform_fee_amount, 0
    FROM public.order_payment_sessions s
    JOIN public.orders o ON o.id = s.order_id
    WHERE s.order_id IS NOT NULL AND s.status IN ('paid', 'refunded')
      AND s.paid_at >= v_from AND s.paid_at < v_to
      AND o.business_policy->>'platform_fee_version' = '1'
  ), report_events AS MATERIALIZED (
    SELECT * FROM events WHERE amount > 0
  ), totals AS (
    SELECT
      COALESCE(sum(amount) FILTER (WHERE kind = 'customer'), 0) AS customer_fee,
      COALESCE(sum(amount) FILTER (WHERE kind = 'driver'), 0) AS driver_fee,
      COALESCE(sum(amount) FILTER (WHERE kind = 'refund'), 0) AS refunds,
      COALESCE(sum(outstanding), 0) AS outstanding,
      count(*) FILTER (WHERE p_kind = 'all' OR kind = p_kind
        OR (p_kind = 'outstanding' AND outstanding > 0)) AS filtered_count
    FROM report_events
  ), page AS (
    SELECT * FROM report_events
    WHERE p_kind = 'all' OR kind = p_kind OR (p_kind = 'outstanding' AND outstanding > 0)
    ORDER BY occurred_at DESC, source DESC, id DESC LIMIT 20 OFFSET p_offset
  )
  SELECT to_jsonb(totals) || jsonb_build_object('rows', COALESCE((
    SELECT jsonb_agg(to_jsonb(page) ORDER BY occurred_at DESC, source DESC, id DESC)
    FROM page
  ), '[]'::jsonb))
  INTO v_result FROM totals;
  RETURN v_result;
END;
$fn$;

CREATE FUNCTION public.admin_platform_fee_report(
  p_start date, p_end date, p_kind text DEFAULT 'all', p_offset integer DEFAULT 0
) RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = ''
RETURN private.admin_platform_fee_report(p_start, p_end, p_kind, p_offset);

REVOKE ALL ON FUNCTION private.admin_platform_fee_report(date,date,text,integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.admin_platform_fee_report(date,date,text,integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.admin_platform_fee_report(date,date,text,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_platform_fee_report(date,date,text,integer) TO authenticated;
