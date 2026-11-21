BEGIN;
SET LOCAL lock_timeout = '5s';
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);

DO $test$
DECLARE
  driver uuid := gen_random_uuid();
  customer uuid := gen_random_uuid();
  test_order uuid := gen_random_uuid();
  photos jsonb;
BEGIN
  INSERT INTO auth.users (id, email, email_confirmed_at)
  VALUES (driver, driver || '@delivery-proof.test', now()),
         (customer, customer || '@delivery-proof.test', now());
  UPDATE public.users SET role = 'driver' WHERE id = driver;
  INSERT INTO public.orders (
    id, customer_id, driver_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code, delivery_fee,
    driver_net_earning, actual_picked_up_at
  ) VALUES (
    test_order, customer, driver, 'delivering', 'Test pickup', 10.77, 106.70,
    'Test delivery', 10.78, 106.71, 'TEST-DELIVERY-' || test_order, 30000,
    20000, now()
  );
  SELECT jsonb_agg(jsonb_build_object(
    'storage_path', format('r2://media/orders/%s/delivery-proofs/delivery/photos/%s_%s.jpg',
      test_order, number, gen_random_uuid()),
    'captured_at', now(), 'captured_lat', 10.78, 'captured_lng', 106.71
  ) ORDER BY number) INTO photos
  FROM generate_series(1, 5) AS number;

  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  BEGIN
    PERFORM public.complete_delivery_with_proofs(test_order, photos);
    RAISE EXCEPTION 'Customer unexpectedly completed the order';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'DRIVER_NOT_ASSIGNED' THEN RAISE; END IF;
  END;

  PERFORM set_config('request.jwt.claim.sub', driver::text, true);
  BEGIN
    PERFORM public.complete_delivery_with_proofs(test_order, photos || jsonb_build_array(photos->0));
    RAISE EXCEPTION 'Six photos unexpectedly accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'INVALID_DELIVERY_PHOTOS' THEN RAISE; END IF;
  END;
  BEGIN
    PERFORM public.complete_delivery_with_proofs(test_order, jsonb_build_array(
      photos->0, jsonb_set(photos->1, '{captured_lat}', '100'::jsonb)
    ));
    RAISE EXCEPTION 'Invalid latitude unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  ASSERT NOT EXISTS (SELECT 1 FROM public.order_delivery_proofs WHERE order_id = test_order);
  ASSERT (SELECT status FROM public.orders WHERE id = test_order) = 'delivering';

  PERFORM public.complete_delivery_with_proofs(test_order, photos);
  PERFORM public.complete_delivery_with_proofs(test_order, photos);
  ASSERT (SELECT status FROM public.orders WHERE id = test_order) = 'delivered';
  ASSERT (SELECT count(*) FROM public.order_status_logs
    WHERE order_id = test_order AND status = 'delivered') = 1;
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 5;
  ASSERT (SELECT storage_path FROM public.order_delivery_proofs
    WHERE order_id = test_order AND stage = 'delivery') = photos->0->>'storage_path';
  ASSERT (SELECT storage_path FROM public.order_delivery_proofs
    WHERE order_id = test_order AND stage = 'delivery_5') = photos->4->>'storage_path';
  BEGIN
    PERFORM public.complete_delivery_with_proofs(test_order, photos - 0);
    RAISE EXCEPTION 'Completed proof set unexpectedly changed';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'INVALID_STATUS_TRANSITION' THEN RAISE; END IF;
  END;
  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 5;
  RESET ROLE;
END;
$test$;

ROLLBACK;
