-- All test inbox entries roll back.
BEGIN;
DO $test$
DECLARE
  customer_user uuid := gen_random_uuid();
  driver_user uuid := gen_random_uuid();
  support_user uuid := gen_random_uuid();
  admin_user uuid := gen_random_uuid();
  driver_send uuid := gen_random_uuid();
  customer_send uuid := gen_random_uuid();
  driver_count integer;
  customer_count integer;
  receipt jsonb;
BEGIN
  IF has_table_privilege('authenticated', 'private.system_announcements', 'SELECT')
    OR has_function_privilege('anon', 'public.send_system_announcement(uuid,text,text,text)', 'EXECUTE')
    OR has_function_privilege('anon', 'public.list_system_announcements(bigint)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Anonymous or direct history access is granted';
  END IF;
  INSERT INTO public.users (id, email, full_name, role) VALUES
    (customer_user, customer_user || '@announcement-test.invalid', 'Customer fixture', 'customer'),
    (driver_user, driver_user || '@announcement-test.invalid', 'Driver fixture', 'driver'),
    (support_user, support_user || '@announcement-test.invalid', 'Support fixture', 'support'),
    (admin_user, admin_user || '@announcement-test.invalid', 'Admin fixture', 'admin');
  SELECT count(*) INTO driver_count FROM public.users WHERE role = 'driver';
  SELECT count(*) INTO customer_count FROM public.users WHERE role = 'customer';

  PERFORM set_config('request.jwt.claim.sub', support_user::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.send_system_announcement(gen_random_uuid(), 'admin', 'Test', 'Test');
    RAISE EXCEPTION 'Staff sent to an unsupported role';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.send_system_announcement(gen_random_uuid(), 'driver', chr(10) || chr(9), 'Test');
    RAISE EXCEPTION 'Staff sent a blank title';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  receipt := public.send_system_announcement(driver_send, 'driver', ' Notices ', 'App maintenance');
  IF receipt IS DISTINCT FROM public.send_system_announcement(driver_send, 'driver', 'Notices', 'App maintenance')
    OR receipt->>'sender_name' IS DISTINCT FROM 'Support fixture'
    OR (receipt->>'recipient_count')::integer IS DISTINCT FROM driver_count THEN
    RAISE EXCEPTION 'The sender, recipient count or retry receipt is wrong';
  END IF;
  BEGIN
    PERFORM public.send_system_announcement(driver_send, 'customer', 'Notices', 'App maintenance');
    RAISE EXCEPTION 'A previous request was reused with different content';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub', admin_user::text, true);
  SET LOCAL ROLE authenticated;
  receipt := public.send_system_announcement(customer_send, 'customer', 'Service', 'Service update');
  IF (receipt->>'recipient_count')::integer IS DISTINCT FROM customer_count
    OR public.list_system_announcements()->0->>'sender_role' IS DISTINCT FROM 'admin'
    OR public.list_system_announcements((receipt->>'sequence')::bigint)->0->>'sender_role'
      IS DISTINCT FROM 'support' THEN
    RAISE EXCEPTION 'Shared history, cursor or Admin receipt is wrong';
  END IF;
  RESET ROLE;

  IF (SELECT count(*) FROM public.notifications WHERE system_announcement_id = driver_send) <> driver_count
    OR (SELECT count(*) FROM public.notifications WHERE system_announcement_id = customer_send) <> customer_count
    OR EXISTS (
      SELECT 1 FROM public.notifications n JOIN public.users u ON u.id = n.user_id
      WHERE (n.system_announcement_id = driver_send AND u.role <> 'driver')
         OR (n.system_announcement_id = customer_send AND u.role <> 'customer')
    ) THEN
    RAISE EXCEPTION 'Fanout crossed roles, duplicated rows or missed recipients';
  END IF;

  PERFORM set_config('request.jwt.claim.sub', driver_user::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.send_system_announcement(gen_random_uuid(), 'driver', 'Test', 'Test');
    RAISE EXCEPTION 'Driver could send a system announcement';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM public.list_system_announcements();
    RAISE EXCEPTION 'Driver could read staff history';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  IF (SELECT count(*) FROM public.notifications WHERE system_announcement_id = driver_send) <> 1
    OR EXISTS (SELECT 1 FROM public.notifications WHERE system_announcement_id = customer_send) THEN
    RAISE EXCEPTION 'Driver inbox saw another recipient or role';
  END IF;
  BEGIN
    UPDATE public.notifications SET title = 'Changed' WHERE system_announcement_id = driver_send;
    RAISE EXCEPTION 'Driver could alter an announcement';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  UPDATE public.notifications SET is_read = true WHERE system_announcement_id = driver_send;
  IF NOT FOUND OR NOT EXISTS (
    SELECT 1 FROM public.notifications WHERE system_announcement_id = driver_send AND is_read
  ) THEN
    RAISE EXCEPTION 'Recipient cannot mark the announcement read';
  END IF;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub', customer_user::text, true);
  SET LOCAL ROLE authenticated;
  IF (SELECT count(*) FROM public.notifications WHERE system_announcement_id = customer_send) <> 1
    OR EXISTS (SELECT 1 FROM public.notifications WHERE system_announcement_id = driver_send) THEN
    RAISE EXCEPTION 'Customer inbox saw another recipient or role';
  END IF;
  RESET ROLE;
END;
$test$;
ROLLBACK;
