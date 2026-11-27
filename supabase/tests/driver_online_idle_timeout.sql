-- Use synthetic accounts and roll back every change.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);

DO $test$
DECLARE
  v_driver uuid := gen_random_uuid();
  v_customer uuid := gen_random_uuid();
  v_order uuid := gen_random_uuid();
  v_next_order uuid := gen_random_uuid();
  v_deadline timestamptz;
  v_profile public.drivers;
BEGIN
  ASSERT NOT has_column_privilege('authenticated', 'public.drivers',
    'online_idle_expires_at', 'UPDATE'), 'Clients can reset the server deadline';
  ASSERT NOT has_function_privilege('authenticated',
    'private.expire_driver_online_idle_sessions()', 'EXECUTE'), 'Worker exposed to clients';
  ASSERT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'driver-online-idle-timeout'
    AND active AND schedule = '15 seconds'), 'Cron job missing';

  INSERT INTO auth.users (id, email, email_confirmed_at)
  VALUES (v_driver, v_driver || '@idle-test.invalid', now()),
         (v_customer, v_customer || '@idle-test.invalid', now());
  UPDATE public.users SET role = 'driver' WHERE id = v_driver;
  INSERT INTO public.drivers (user_id, is_available, approval_status)
  VALUES (v_driver, false, 'approved')
  ON CONFLICT (user_id) DO UPDATE SET is_available = false, approval_status = 'approved';

  PERFORM set_config('request.jwt.claim.sub', v_driver::text, true);
  PERFORM public.configure_driver_online_pin('123456');
  ASSERT public.set_driver_online_with_location(80, 160, '123456')->>'status' = 'online';
  SELECT online_idle_expires_at INTO v_deadline FROM public.drivers WHERE user_id = v_driver;
  ASSERT v_deadline BETWEEN clock_timestamp() + interval '119 minutes'
    AND clock_timestamp() + interval '2 hours', 'PIN Online must start a two-hour window';

  UPDATE public.drivers SET location_updated_at = clock_timestamp() WHERE user_id = v_driver;
  PERFORM public.set_driver_online_with_location(80, 160, '123456');
  PERFORM private.expire_driver_online_idle_sessions();
  ASSERT (SELECT is_available AND online_idle_expires_at = v_deadline
    FROM public.drivers WHERE user_id = v_driver), 'GPS or PIN retry changed the live window';

  PERFORM set_config('request.jwt.claim.sub', '', true);
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code, assignment_expires_at)
  VALUES (v_order, v_customer, 'pending', 'Test pickup', 80, 160,
          'Test delivery', 80.001, 160, 'IDLE-TEST-' || v_order, clock_timestamp() + interval '15 minutes'),
         (v_next_order, v_customer, 'pending', 'Test pickup', 80, 160,
          'Test delivery', 80.001, 160, 'IDLE-TEST-' || v_next_order, clock_timestamp() + interval '15 minutes');

  UPDATE public.orders SET offered_driver_id = v_driver,
    offer_expires_at = clock_timestamp() + interval '1 minute' WHERE id = v_order;
  UPDATE public.drivers SET online_idle_expires_at = clock_timestamp() - interval '1 second'
    WHERE user_id = v_driver;
  PERFORM private.expire_driver_online_idle_sessions();
  ASSERT (SELECT is_available FROM public.drivers WHERE user_id = v_driver),
    'A live offer must outlast the idle deadline';

  PERFORM set_config('request.jwt.claim.sub', v_driver::text, true);
  PERFORM public.accept_order(v_order);
  ASSERT (SELECT is_available AND online_idle_expires_at IS NULL FROM public.drivers WHERE user_id = v_driver),
    'An accepted offer must suspend the timer';
  PERFORM set_config('request.jwt.claim.sub', '', true);

  -- Simulate an older deadline while the driver is working.
  UPDATE public.drivers SET online_idle_expires_at = clock_timestamp() - interval '1 second'
    WHERE user_id = v_driver;
  PERFORM private.expire_driver_online_idle_sessions();
  ASSERT (SELECT is_available FROM public.drivers WHERE user_id = v_driver), 'Assigned work interrupted';
  ASSERT private.is_driver_idle_blocking_status('returning')
    AND private.is_driver_idle_blocking_status('risk_hold'), 'Custody must prevent timeout';
  UPDATE public.orders SET status = 'cancelled' WHERE id = v_order;
  ASSERT (SELECT online_idle_expires_at BETWEEN clock_timestamp() + interval '119 minutes'
    AND clock_timestamp() + interval '2 hours' FROM public.drivers WHERE user_id = v_driver),
    'Finishing the last task must start a new waiting window';

  UPDATE public.orders SET offered_driver_id = v_driver,
    offer_expires_at = clock_timestamp() + interval '1 minute' WHERE id = v_next_order;
  UPDATE public.drivers SET online_idle_expires_at = clock_timestamp() - interval '1 second'
    WHERE user_id = v_driver;
  BEGIN
    UPDATE public.orders SET offer_expires_at = offer_expires_at + interval '1 second' WHERE id = v_next_order;
    RAISE EXCEPTION 'An offer extended the expired waiting window';
  EXCEPTION WHEN unique_violation THEN
    IF SQLERRM <> 'DRIVER_OFFLINE' THEN RAISE; END IF;
  END;

  UPDATE public.orders SET offer_expires_at = clock_timestamp() - interval '1 second' WHERE id = v_next_order;
  PERFORM private.expire_driver_online_idle_sessions();
  SELECT * INTO v_profile FROM public.drivers WHERE user_id = v_driver;
  ASSERT NOT v_profile.is_available AND v_profile.online_idle_expires_at IS NULL
    AND v_profile.acceptance_locked_until IS NULL, 'Auto-Offline should only end the waiting session';
  ASSERT (SELECT offered_driver_id = v_driver FROM public.orders WHERE id = v_next_order),
    'Auto-Offline must leave offer expiration to the existing workflow';
  ASSERT NOT EXISTS (SELECT 1 FROM public.notifications WHERE user_id = v_driver),
    'Auto-Offline must not send a driver notification';
  PERFORM private.expire_driver_online_idle_sessions();
  ASSERT (SELECT updated_at = v_profile.updated_at FROM public.drivers WHERE user_id = v_driver),
    'Processing the same session again rewrites the driver';

  PERFORM set_config('request.jwt.claim.sub', v_driver::text, true);
  ASSERT public.set_driver_online_with_location(80, 160, '123456')->>'status' = 'online';
  ASSERT (SELECT is_available AND online_idle_expires_at > clock_timestamp()
    FROM public.drivers WHERE user_id = v_driver), 'PIN must start a fresh window after Auto-Offline';
  PERFORM public.set_driver_availability(false);
  ASSERT (SELECT NOT is_available AND online_idle_expires_at IS NULL
    FROM public.drivers WHERE user_id = v_driver), 'Manual Offline must clear the current window';
END;
$test$;

SELECT 'driver_online_idle_timeout passed' AS result;
ROLLBACK;
