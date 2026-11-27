-- Keep the existing top-up category for wallet history and operations queries.
ALTER TABLE public.driver_wallet_transactions
  DROP CONSTRAINT driver_wallet_topup_provider_check,
  ADD CONSTRAINT driver_wallet_topup_provider_check CHECK (
    transaction_type <> 'vnpay_topup'
    OR (provider IN ('vnpay', 'payos') AND provider_txn_ref IS NOT NULL)
  );

CREATE SEQUENCE private.payos_wallet_order_code AS bigint
  START WITH 1700000000 MAXVALUE 2147483647 NO CYCLE;

CREATE FUNCTION public.create_payos_driver_wallet_topup(p_driver_id uuid, p_amount bigint)
RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  order_code bigint;
  settings record;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.users u JOIN public.drivers d ON d.user_id = u.id
    JOIN auth.users account ON account.id = u.id
    WHERE u.id = p_driver_id AND u.role = 'driver' AND d.approval_status = 'approved'
      AND (account.banned_until IS NULL OR account.banned_until <= statement_timestamp())
  ) THEN
    RAISE EXCEPTION 'APPROVED_DRIVER_REQUIRED' USING ERRCODE = '42501';
  END IF;
  SELECT private.business_number(private.current_business_settings(), 'topup_min') AS minimum,
         private.business_number(private.current_business_settings(), 'topup_max') AS maximum
  INTO settings;
  IF p_amount IS NULL OR p_amount < settings.minimum OR p_amount > settings.maximum THEN
    RAISE EXCEPTION 'TOPUP_AMOUNT_INVALID' USING ERRCODE = '22023';
  END IF;
  order_code := nextval('private.payos_wallet_order_code'::regclass);
  INSERT INTO public.driver_wallet_transactions
    (driver_id, transaction_type, status, amount, provider, provider_txn_ref, idempotency_key)
  VALUES (p_driver_id, 'vnpay_topup', 'pending', p_amount, 'payos',
    order_code::text, 'payos-topup:' || order_code);
  RETURN order_code;
END;
$$;

CREATE FUNCTION public.complete_payos_driver_wallet_topup(
  p_order_code bigint, p_link_id text, p_amount bigint
) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  topup public.driver_wallet_transactions%ROWTYPE;
BEGIN
  SELECT * INTO topup FROM public.driver_wallet_transactions
  WHERE provider = 'payos' AND transaction_type = 'vnpay_topup'
    AND provider_txn_ref = p_order_code::text
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'TOPUP_NOT_FOUND' USING ERRCODE = 'P0002'; END IF;
  IF p_link_id IS NULL OR p_link_id = ''
    OR topup.metadata->>'payos_payment_link_id' IS DISTINCT FROM p_link_id
    OR topup.amount IS DISTINCT FROM p_amount THEN
    RAISE EXCEPTION 'TOPUP_PAYMENT_MISMATCH' USING ERRCODE = '22023';
  END IF;
  IF topup.status = 'completed' THEN RETURN false; END IF;
  IF topup.status <> 'pending' THEN
    RAISE EXCEPTION 'TOPUP_NOT_PENDING' USING ERRCODE = '22023';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(topup.driver_id::text, 0));
  UPDATE public.driver_wallet_transactions SET
    status = 'completed', available_delta = topup.amount,
    provider_transaction_no = p_link_id, provider_response_code = '00',
    completed_at = clock_timestamp()
  WHERE id = topup.id;
  RETURN true;
END;
$$;

REVOKE ALL ON FUNCTION public.create_payos_driver_wallet_topup(uuid, bigint),
  public.complete_payos_driver_wallet_topup(bigint, text, bigint)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_payos_driver_wallet_topup(uuid, bigint),
  public.complete_payos_driver_wallet_topup(bigint, text, bigint)
  TO service_role;
