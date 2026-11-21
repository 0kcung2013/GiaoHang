-- All fixtures roll back. No real mode/offer/quota is retained by this script.
BEGIN;
SET LOCAL statement_timeout='20s';
SELECT set_config('giaohang.road_dispatch_requested','yes',true);
DO $test$
DECLARE
  v_user uuid; v_other uuid; v_driver public.drivers;
  v_expiry timestamptz; v_status jsonb; v_failed boolean;
  v_today date := (clock_timestamp() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date;
BEGIN
  IF has_function_privilege('anon','public.get_driver_destination_usage()','EXECUTE')
    OR has_function_privilege('authenticated','private.driver_destination_usage(public.drivers,timestamptz)','EXECUTE') THEN
    RAISE EXCEPTION 'Quota RPC privileges are too broad';
  END IF;
  SELECT d.user_id INTO v_user FROM public.drivers d WHERE d.approval_status='approved'
    AND NOT EXISTS(SELECT 1 FROM public.orders o
      WHERE (o.driver_id=d.user_id AND o.status IN ('assigned','picking_up','delivering','return_approved','returning'))
      OR (o.offered_driver_id=d.user_id AND o.driver_id IS NULL AND o.status IN ('pending','confirmed') AND o.offer_expires_at>clock_timestamp()))
    ORDER BY d.user_id LIMIT 1;
  IF v_user IS NULL THEN RAISE EXCEPTION 'Idle approved driver required'; END IF;
  PERFORM set_config('giaohang.destination_usage_test_user',v_user::text,true);
  UPDATE public.drivers SET dispatch_mode='nearby',operating_area_id=NULL,
    destination_lat=NULL,destination_lng=NULL,destination_label=NULL,destination_expires_at=NULL,
    destination_usage_date=NULL,destination_usage_count=0 WHERE user_id=v_user;
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  v_status := public.get_driver_destination_usage();
  IF (v_status->>'used_today')::integer<>0 OR (v_status->>'daily_limit')::integer<>2
    OR ((v_status->>'resets_at')::timestamptz AT TIME ZONE 'Asia/Ho_Chi_Minh')::time<>'00:00:00'::time
    OR (v_status->>'resets_at')::timestamptz<=(v_status->>'server_now')::timestamptz THEN
    RAISE EXCEPTION 'Initial quota / next Vietnam midnight is incorrect';
  END IF;
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.81,106.7,'First');
  SELECT * INTO v_driver FROM public.drivers WHERE user_id=v_user;
  v_expiry := v_driver.destination_expires_at;
  IF v_driver.destination_usage_date<>v_today OR v_driver.destination_usage_count<>1 THEN
    RAISE EXCEPTION 'First activation did not consume exactly one use';
  END IF;
  -- Current and legacy apps share accounting; retry does not extend expiry.
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.81,106.7,'Renamed',5000);
  SELECT * INTO v_driver FROM public.drivers WHERE user_id=v_user;
  IF v_driver.destination_usage_count<>1 OR v_driver.destination_expires_at IS DISTINCT FROM v_expiry
    OR v_driver.nearby_delivery_limit_m<>5000 THEN
    RAISE EXCEPTION 'Identical live destination must be idempotent across RPC versions';
  END IF;
  v_failed := false;
  BEGIN PERFORM public.set_driver_dispatch_preferences('destination',NULL,95,106.7,'Invalid');
  EXCEPTION WHEN OTHERS THEN IF SQLERRM='INVALID_DESTINATION' THEN v_failed:=true; ELSE RAISE; END IF; END;
  IF NOT v_failed OR (SELECT destination_usage_count FROM public.drivers WHERE user_id=v_user)<>1 THEN
    RAISE EXCEPTION 'Invalid save consumed quota';
  END IF;
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.82,106.7,'Second',NULL);
  v_failed := false;
  BEGIN PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.83,106.7,'Third');
  EXCEPTION WHEN OTHERS THEN IF SQLERRM='DESTINATION_DAILY_LIMIT_REACHED' THEN v_failed:=true; ELSE RAISE; END IF; END;
  SELECT * INTO v_driver FROM public.drivers WHERE user_id=v_user;
  IF NOT v_failed OR v_driver.destination_usage_count<>2 OR v_driver.destination_lat<>10.82 THEN
    RAISE EXCEPTION 'Third activation must leave the second destination and quota unchanged';
  END IF;
  v_expiry := v_driver.destination_expires_at;
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.82,106.7,'Second retry');
  IF (SELECT destination_expires_at FROM public.drivers WHERE user_id=v_user) IS DISTINCT FROM v_expiry THEN
    RAISE EXCEPTION 'Repeated save extended session after exhausting quota';
  END IF;
  PERFORM public.set_driver_dispatch_preferences('nearby');
  v_failed := false;
  BEGIN PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.82,106.7,'Restart');
  EXCEPTION WHEN OTHERS THEN IF SQLERRM='DESTINATION_DAILY_LIMIT_REACHED' THEN v_failed:=true; ELSE RAISE; END IF; END;
  IF NOT v_failed OR (public.get_driver_destination_usage()->>'used_today')::integer<>2 THEN
    RAISE EXCEPTION 'Ending a session must not refund quota';
  END IF;
  -- Midnight is evaluated in Vietnam, independent of the database session TZ.
  v_driver.destination_usage_date := date '2026-11-20'; v_driver.destination_usage_count := 2;
  IF (private.driver_destination_usage(v_driver,'2026-11-20T16:59:59Z')->>'used_today')::integer<>2
    OR (private.driver_destination_usage(v_driver,'2026-11-20T17:00:00Z')->>'used_today')::integer<>0
    OR (private.driver_destination_usage(v_driver,'2026-11-20T17:00:00Z')->>'resets_at')::timestamptz<>'2026-11-21T17:00:00Z'::timestamptz THEN
    RAISE EXCEPTION '00:00 Vietnam reset boundary failed';
  END IF;
  UPDATE public.drivers SET destination_usage_date=v_today-1,destination_usage_count=2 WHERE user_id=v_user;
  IF (public.get_driver_destination_usage()->>'used_today')::integer<>0 THEN
    RAISE EXCEPTION 'Yesterday usage must be zero for today before any write';
  END IF;
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.82,106.7,'New day',NULL);
  IF (SELECT destination_usage_count FROM public.drivers WHERE user_id=v_user)<>1 THEN
    RAISE EXCEPTION 'First use on a new day must reset counter to one';
  END IF;
  UPDATE public.drivers SET destination_expires_at=clock_timestamp()-interval '1 minute' WHERE user_id=v_user;
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.82,106.7,'Renew expired');
  IF (public.get_driver_destination_usage()->>'used_today')::integer<>2 THEN
    RAISE EXCEPTION 'Expired session renewal must consume another use';
  END IF;
  -- An old session may continue across midnight without renewal or consumption.
  UPDATE public.drivers SET destination_usage_date=v_today-1 WHERE user_id=v_user;
  SELECT destination_expires_at INTO v_expiry FROM public.drivers WHERE user_id=v_user;
  PERFORM public.set_driver_dispatch_preferences('destination',NULL,10.82,106.7,'Continue old session');
  IF (public.get_driver_destination_usage()->>'used_today')::integer<>0
    OR (SELECT destination_expires_at FROM public.drivers WHERE user_id=v_user) IS DISTINCT FROM v_expiry THEN
    RAISE EXCEPTION 'Midnight must not renew an existing live session';
  END IF;
  SELECT id INTO v_other FROM public.users WHERE role='customer' LIMIT 1;
  PERFORM set_config('request.jwt.claim.sub',v_other::text,true);
  v_failed := false;
  BEGIN PERFORM public.get_driver_destination_usage();
  EXCEPTION WHEN OTHERS THEN IF SQLERRM='DRIVER_REQUIRED' THEN v_failed:=true; ELSE RAISE; END IF; END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Customer read a driver quota'; END IF;
  PERFORM set_config('request.jwt.claim.sub','',true);
  v_failed := false;
  BEGIN PERFORM public.get_driver_destination_usage();
  EXCEPTION WHEN OTHERS THEN IF SQLERRM='DRIVER_REQUIRED' THEN v_failed:=true; ELSE RAISE; END IF; END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Missing identity read a driver quota'; END IF;
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
END $test$;
SET LOCAL ROLE authenticated;
DO $client$
DECLARE v_failed boolean := false;
BEGIN
  BEGIN
    UPDATE public.drivers SET destination_usage_count=0,destination_usage_date=NULL
      WHERE user_id=current_setting('giaohang.destination_usage_test_user')::uuid;
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='DISPATCH_PREFERENCES_RPC_REQUIRED' OR SQLSTATE='42501' THEN v_failed:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Client directly rewrote its destination quota'; END IF;
  PERFORM public.get_driver_destination_usage();
END $client$;
RESET ROLE;
ROLLBACK;
