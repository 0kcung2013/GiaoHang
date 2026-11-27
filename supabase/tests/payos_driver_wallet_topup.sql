-- Uses an existing approved driver and rolls back every wallet write.
BEGIN;
DO $test$
DECLARE
  driver uuid;
  amount bigint := private.business_number(private.current_business_settings(), 'topup_min');
  code bigint;
BEGIN
  SELECT u.id INTO STRICT driver FROM public.users u JOIN public.drivers d ON d.user_id = u.id
    JOIN auth.users a ON a.id = u.id
  WHERE u.role = 'driver' AND d.approval_status = 'approved'
    AND (a.banned_until IS NULL OR a.banned_until <= statement_timestamp())
  ORDER BY u.id LIMIT 1;
  IF has_function_privilege('authenticated','public.create_payos_driver_wallet_topup(uuid,bigint)','EXECUTE')
    OR has_function_privilege('authenticated','public.complete_payos_driver_wallet_topup(bigint,text,bigint)','EXECUTE') THEN
    RAISE EXCEPTION 'Wallet mutation available to client';
  END IF;
  code := public.create_payos_driver_wallet_topup(driver, amount);
  BEGIN
    PERFORM public.complete_payos_driver_wallet_topup(code, 'fixture-link', amount);
    RAISE EXCEPTION 'Unbound link accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  UPDATE public.driver_wallet_transactions SET metadata = '{"payos_payment_link_id":"fixture-link"}'
  WHERE provider = 'payos' AND provider_txn_ref = code::text;
  BEGIN
    PERFORM public.complete_payos_driver_wallet_topup(code, 'fixture-link', amount + 1);
    RAISE EXCEPTION 'Wrong amount accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  IF NOT public.complete_payos_driver_wallet_topup(code, 'fixture-link', amount)
    OR public.complete_payos_driver_wallet_topup(code, 'fixture-link', amount) THEN
    RAISE EXCEPTION 'Missing credit or duplicate credit';
  END IF;
  IF (SELECT sum(available_delta) FROM public.driver_wallet_transactions
      WHERE provider = 'payos' AND provider_txn_ref = code::text AND status = 'completed')
      IS DISTINCT FROM amount::numeric THEN
    RAISE EXCEPTION 'Wrong ledger credit';
  END IF;
END;
$test$;
ROLLBACK;
