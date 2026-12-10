-- Test the real authenticated support inbox with synthetic, rolled-back data.
BEGIN;
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);
DO $test$
DECLARE
  customer uuid := gen_random_uuid();
  other_customer uuid := gen_random_uuid();
  staff uuid := gen_random_uuid();
  delivered uuid := gen_random_uuid();
  expired uuid := gen_random_uuid();
  pending uuid := gen_random_uuid();
  ticket_id uuid;
  subject text := 'Người nhận báo chưa nhận được hàng';
BEGIN
  INSERT INTO auth.users (id, email, email_confirmed_at)
  SELECT id, id || '@missing-delivery-test.invalid', clock_timestamp()
  FROM unnest(ARRAY[customer, other_customer, staff]) AS users(id);
  UPDATE public.users SET role = 'support' WHERE id = staff;

  INSERT INTO public.orders (
    id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code, actual_delivered_at
  ) VALUES
    (delivered, customer, 'delivered', 'Test', 80, 160, 'Test', 80.001, 160,
      'MISSING-' || delivered, clock_timestamp() - interval '24 hours'),
    (expired, customer, 'delivered', 'Test', 80, 160, 'Test', 80.001, 160,
      'MISSING-' || expired, clock_timestamp() - interval '168 hours'),
    (pending, customer, 'pending', 'Test', 80, 160, 'Test', 80.001, 160,
      'MISSING-' || pending, NULL);

  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  INSERT INTO public.support_tickets (order_id, requester_id, created_by, subject, message, priority)
  VALUES (delivered, customer, customer, subject, 'Người nhận đã kiểm tra và chưa có hàng.', 'high')
  RETURNING id INTO ticket_id;

  BEGIN
    INSERT INTO public.support_tickets (order_id, requester_id, created_by, subject, message)
    VALUES (delivered, customer, customer, ' ' || subject, 'Yêu cầu gửi từ thiết bị khác.');
    RAISE EXCEPTION 'Allowed two open missing-delivery tickets';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.support_tickets (order_id, requester_id, created_by, subject, message)
    VALUES (expired, customer, customer, subject, 'Đã hết hạn báo chưa nhận hàng.');
    RAISE EXCEPTION 'Allowed a ticket at or after 168 hours';
  EXCEPTION WHEN check_violation THEN
    ASSERT SQLERRM = 'CUSTOMER_ORDER_FEEDBACK_EXPIRED';
  END;

  BEGIN
    INSERT INTO public.support_tickets (order_id, requester_id, created_by, subject, message)
    VALUES (pending, customer, customer, subject, 'Đơn này chưa giao.');
    RAISE EXCEPTION 'Allowed this complaint for an unfinished order';
  EXCEPTION WHEN check_violation THEN
    ASSERT SQLERRM = 'MISSING_DELIVERY_ORDER_UNAVAILABLE';
  END;

  PERFORM set_config('request.jwt.claim.sub', other_customer::text, true);
  BEGIN
    INSERT INTO public.support_tickets (order_id, requester_id, created_by, subject, message)
    VALUES (delivered, other_customer, other_customer, subject, 'Đơn của tài khoản khác.');
    RAISE EXCEPTION 'Allowed this complaint for another customer order';
  EXCEPTION WHEN check_violation OR insufficient_privilege THEN NULL;
  END;

  PERFORM set_config('request.jwt.claim.sub', staff::text, true);
  ASSERT EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = ticket_id AND t.order_id = delivered AND t.priority = 'high'
  ), 'The support inbox lost the ticket or linked order';
  ASSERT public.get_goods_recovery_context(delivered)->>'settlement_final' = 'true',
    'Support cannot open recovery context for the delivered order';

  RESET ROLE;
  UPDATE public.orders SET actual_delivered_at = clock_timestamp() - interval '169 hours'
    WHERE id = delivered;
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  PERFORM public.post_support_ticket_message(ticket_id, 'Bổ sung thông tin về lần liên hệ.', 'public');

  RESET ROLE;
  ASSERT NOT EXISTS (SELECT 1 FROM public.driver_goods_recoveries WHERE order_id = delivered),
    'Opening a customer complaint created a recovery decision';
END;
$test$;
ROLLBACK;
