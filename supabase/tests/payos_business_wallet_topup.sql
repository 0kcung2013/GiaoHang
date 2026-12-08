-- Uses an existing owner. All ledger and audit writes are rolled back.
BEGIN;
DO $test$
DECLARE
  v_owner uuid;
  v_outsider uuid;
  v_amount bigint := private.business_number(private.current_business_settings(), 'topup_min');
  v_code bigint;
  v_key text;
  v_before record;
  v_after record;
BEGIN
  SELECT id INTO STRICT v_owner FROM public.users
  WHERE role = 'customer' AND customer_type = 'business' AND private.account_enabled(id)
  ORDER BY id LIMIT 1;
  SELECT id INTO v_outsider FROM public.users
  WHERE role = 'customer' AND customer_type = 'individual'
  ORDER BY id LIMIT 1;
  IF has_function_privilege('authenticated', 'public.create_payos_business_wallet_topup(uuid,bigint)', 'EXECUTE')
    OR has_function_privilege('authenticated', 'public.complete_payos_business_wallet_topup(bigint,text,bigint)', 'EXECUTE')
    OR has_function_privilege('anon', 'public.create_payos_business_wallet_topup(uuid,bigint)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Client can mutate the payOS ledger';
  END IF;
  BEGIN
    PERFORM public.create_payos_business_wallet_topup(coalesce(v_outsider, gen_random_uuid()), v_amount);
    RAISE EXCEPTION 'Non-owner accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM public.create_payos_business_wallet_topup(v_owner, v_amount - 1);
    RAISE EXCEPTION 'Amount below minimum accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;

  PERFORM set_config('request.jwt.claim.sub', v_owner::text, true);
  SELECT * INTO v_before FROM public.get_customer_wallet_summary();
  v_code := public.create_payos_business_wallet_topup(v_owner, v_amount);
  v_key := 'payos-business-topup:' || v_code;
  SELECT * INTO v_after FROM public.get_customer_wallet_summary();
  IF v_before.available_balance <> v_after.available_balance OR EXISTS (
    SELECT 1 FROM public.get_customer_wallet_transactions() WHERE idempotency_key = v_key
  ) THEN RAISE EXCEPTION 'Pending link appeared as a posted wallet entry'; END IF;
  BEGIN
    PERFORM public.complete_payos_business_wallet_topup(v_code, 'fixture-link', v_amount);
    RAISE EXCEPTION 'Unbound link accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  UPDATE public.customer_wallet_transactions
  SET metadata = metadata || '{"payos_payment_link_id":"fixture-link"}'
  WHERE idempotency_key = v_key;
  BEGIN
    PERFORM public.complete_payos_business_wallet_topup(v_code, 'wrong-link', v_amount);
    RAISE EXCEPTION 'Wrong link accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.complete_payos_business_wallet_topup(v_code, 'fixture-link', v_amount + 1);
    RAISE EXCEPTION 'Wrong amount accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  IF NOT public.complete_payos_business_wallet_topup(v_code, 'fixture-link', v_amount) THEN
    RAISE EXCEPTION 'First credit missing';
  END IF;
  IF public.complete_payos_business_wallet_topup(v_code, 'fixture-link', v_amount) THEN
    RAISE EXCEPTION 'Duplicate credit';
  END IF;
  SELECT * INTO v_after FROM public.get_customer_wallet_summary();
  IF v_after.available_balance <> v_before.available_balance + v_amount
    OR v_after.total_received <> v_before.total_received THEN
    RAISE EXCEPTION 'Wrong balance or inflated COD receipts';
  END IF;
  IF jsonb_array_length(private.get_business_portal_records(
    'transactions', now() - interval '1 day', now() + interval '1 day', v_code::text,
    'payos_topup', NULL, 0
  )->'rows') <> 1 THEN
    RAISE EXCEPTION 'Posted credit is missing from business transaction search';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.business_audit_events a
    JOIN public.customer_wallet_transactions t ON t.id = a.transaction_id
    WHERE a.owner_id = v_owner AND t.idempotency_key = v_key
  ) THEN RAISE EXCEPTION 'Wallet credit has no audit event'; END IF;
END;
$test$;
ROLLBACK;
