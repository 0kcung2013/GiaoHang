-- Regression: a GPS ticket escalated to a risk report plus unlinked tickets.
-- Run with a migration role. No R2 operations. All fixtures roll back.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '15s';
SET LOCAL plpgsql.check_asserts = on;
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);

DO $test$
DECLARE
  driver uuid := gen_random_uuid();
  customer uuid := gen_random_uuid();
  staff uuid := gen_random_uuid();
  test_order uuid := gen_random_uuid();
  linked uuid;
  unlinked uuid;
  other_ticket uuid;
  report public.risk_reports%ROWTYPE;
  photos jsonb;
BEGIN
  INSERT INTO auth.users (id, email, email_confirmed_at)
  VALUES (driver, driver || '@order-close.test', now()),
         (customer, customer || '@order-close.test', now()),
         (staff, staff || '@order-close.test', now());
  UPDATE public.users SET role = 'driver' WHERE id = driver;
  UPDATE public.users SET role = 'support' WHERE id = staff;
  INSERT INTO public.orders (
    id, customer_id, driver_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code, delivery_fee,
    driver_net_earning, actual_picked_up_at
  ) VALUES (
    test_order, customer, driver, 'delivering', 'Test pickup', 10.77, 106.70,
    'Test delivery', 10.78, 106.71, 'TEST-TICKET-' || test_order, 30000,
    20000, now()
  );
  photos := jsonb_build_array(jsonb_build_object(
    'storage_path', format('r2://media/orders/%s/delivery-proofs/delivery/photos/1_%s.jpg',
      test_order, gen_random_uuid()),
    'captured_at', now(), 'captured_lat', 10.78, 'captured_lng', 106.71
  ));

  linked := private.create_monitoring_ticket(test_order, driver,
    'Giám sát: mất GPS khi đang giữ hàng', 'Test delivery GPS incident');
  unlinked := private.create_monitoring_ticket(test_order, customer,
    'Giám sát: mất GPS khi đang giữ hàng', 'Test customer GPS incident');
  PERFORM set_config('request.jwt.claim.sub', staff::text, true);
  SET LOCAL ROLE authenticated;
  PERFORM public.accept_support_ticket(linked);
  report := public.convert_support_ticket_to_risk(linked, 'other', 'medium',
    'Synthetic incident', 'Synthetic incident for delivery regression', NULL);
  PERFORM public.save_goods_recovery(test_order, driver, clock_timestamp(),
    'missing', 'Pending review during GPS incident', 50000, 2, 'warning', 0);
  INSERT INTO public.support_tickets(order_id,requester_id,created_by,subject,message)
    VALUES(test_order,driver,staff,'Delivery help','Test assigned ticket') RETURNING id INTO other_ticket;

  PERFORM set_config('request.jwt.claim.sub', driver::text, true);
  -- An actual requester edit must still be rejected by the ticket validator.
  RESET ROLE;
  BEGIN
    UPDATE public.support_tickets SET status = 'resolved', resolution = 'Not allowed'
    WHERE id = other_ticket;
    RAISE EXCEPTION 'Driver closed a ticket directly';
  EXCEPTION WHEN insufficient_privilege THEN
    IF SQLERRM <> 'Requester can only update activity by replying' THEN RAISE; END IF;
  END;
  SET LOCAL ROLE authenticated;
  PERFORM set_config('giaohang.auto_close_order_ticket', '', true);
  PERFORM public.complete_delivery_with_proofs(test_order, photos);
  ASSERT current_setting('giaohang.auto_close_order_ticket', true) = '',
    'Automatic close leaked a ticket id into the caller';
  PERFORM public.complete_delivery_with_proofs(test_order, photos);
  RESET ROLE;
  ASSERT (SELECT status FROM public.orders WHERE id = test_order) = 'delivered';
  ASSERT (SELECT count(*) FROM public.order_status_logs
    WHERE order_id = test_order AND status = 'delivered') = 1;
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 1;
  ASSERT (SELECT count(*) FROM public.driver_wallet_transactions
    WHERE order_id = test_order AND transaction_type IN ('prepaid_earning', 'cod_settlement')) = 1;
  ASSERT (SELECT status FROM public.risk_reports WHERE id = report.id) = 'resolved';
  ASSERT EXISTS (SELECT 1 FROM public.driver_goods_recoveries
    WHERE order_id = test_order AND approved_at IS NULL AND amount_collected = 0);
  ASSERT (SELECT count(*) FROM public.support_tickets WHERE id IN (linked,unlinked,other_ticket)
    AND status = 'resolved' AND resolved_at IS NOT NULL) = 3;
END;
$test$;
ROLLBACK;
