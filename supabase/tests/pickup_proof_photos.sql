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
  VALUES (driver, driver || '@pickup-proof.test', now()),
         (customer, customer || '@pickup-proof.test', now());
  UPDATE public.users SET role = 'driver' WHERE id = driver;

  INSERT INTO public.orders (
    id, customer_id, driver_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code
  ) VALUES (
    test_order, customer, driver, 'picking_up', 'Test pickup', 10.77, 106.70,
    'Test delivery', 10.78, 106.71, 'TEST-PICKUP-' || test_order
  );

  SELECT jsonb_agg(jsonb_build_object(
    'storage_path', format('r2://media/orders/%s/delivery-proofs/pickup/photos/%s_%s.jpg',
      test_order, number, gen_random_uuid()),
    'captured_at', now(), 'captured_lat', 10.77, 'captured_lng', 106.70
  ) ORDER BY number) INTO photos
  FROM generate_series(1, 5) AS number;

  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  BEGIN
    PERFORM public.save_pickup_proofs(test_order, photos);
    RAISE EXCEPTION 'Customer unexpectedly saved driver photos';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'PICKUP_ASSIGNMENT_CHANGED' THEN RAISE; END IF;
  END;

  PERFORM set_config('request.jwt.claim.sub', driver::text, true);
  INSERT INTO public.order_delivery_proofs (order_id, driver_id, stage, storage_path)
  VALUES (test_order, driver, 'pickup', 'legacy/' || test_order)
  ON CONFLICT (order_id, stage) DO UPDATE SET storage_path = EXCLUDED.storage_path;

  PERFORM public.save_pickup_proofs(test_order, photos);
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 5;

  BEGIN
    PERFORM public.save_pickup_proofs(test_order, photos || jsonb_build_array(photos->0));
    RAISE EXCEPTION 'Six pickup photos unexpectedly accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'INVALID_PICKUP_PHOTOS' THEN RAISE; END IF;
  END;
  BEGIN
    PERFORM public.save_pickup_proofs(test_order, jsonb_build_array(
      photos->0, jsonb_set(photos->1, '{captured_lat}', '100'::jsonb)
    ));
    RAISE EXCEPTION 'Invalid latitude unexpectedly accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 5;
  ASSERT (SELECT actual_picked_up_at FROM public.orders WHERE id = test_order) IS NULL;

  -- Removing the first photo moves the second into the legacy primary slot.
  PERFORM public.save_pickup_proofs(test_order, photos - 0);
  PERFORM public.save_pickup_proofs(test_order, photos - 0);
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 4;
  ASSERT (SELECT storage_path FROM public.order_delivery_proofs
    WHERE order_id = test_order AND stage = 'pickup') = photos->1->>'storage_path';
  ASSERT NOT EXISTS (SELECT 1 FROM public.order_delivery_proofs
    WHERE order_id = test_order AND stage = 'pickup_5');

  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id = test_order) = 4;
  RESET ROLE;
END;
$test$;

ROLLBACK;
