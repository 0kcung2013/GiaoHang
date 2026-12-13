-- All sample orders and test observations roll back.
BEGIN;
SET LOCAL lock_timeout = '5s';
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);
SELECT set_config('request.jwt.claims', '{}', true);

DO $$
DECLARE
  v_customer uuid;
  v_driver uuid;
  v_order uuid := gen_random_uuid();
  v_warehouse_1_lat constant double precision := 10.8909426410856;
  v_warehouse_1_lng constant double precision := 106.701318121305;
  v_off_peak constant timestamptz := '2026-12-09 12:00+07';
  v_peak constant timestamptz := '2026-12-09 18:00+07';
  v_anchor timestamptz;
  v_snapshot jsonb;
  v_check record;
BEGIN
  SELECT * INTO STRICT v_check FROM public.predict_warehouse_pickup_minutes(
    v_warehouse_1_lat, v_warehouse_1_lng, v_off_peak);
  IF v_check.pickup_minutes <> 3 OR v_check.sample_source <> 'synthetic'
    OR v_check.sample_count <> 24 THEN RAISE EXCEPTION 'Warehouse 1 seed fit failed'; END IF;
  SELECT * INTO STRICT v_check FROM public.predict_warehouse_pickup_minutes(10.89104, 106.70141, v_peak);
  IF v_check.pickup_minutes <> 10 OR v_check.sample_source <> 'synthetic'
    OR v_check.sample_count <> 24 THEN RAISE EXCEPTION 'Warehouse 2 seed fit failed'; END IF;
  IF EXISTS (SELECT 1 FROM public.predict_warehouse_pickup_minutes(999, 999, v_peak))
    THEN RAISE EXCEPTION 'Invalid coordinates received a prediction'; END IF;

  -- Verify general pickup location capture and global fallback.
  SELECT id INTO STRICT v_customer FROM public.users WHERE role = 'customer' LIMIT 1;
  SELECT d.user_id INTO STRICT v_driver FROM public.drivers d
  WHERE NOT EXISTS (SELECT 1 FROM public.orders o WHERE o.driver_id = d.user_id
    AND o.status IN ('assigned', 'picking_up', 'delivering')) LIMIT 1;
  INSERT INTO public.orders (
    id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code
  ) VALUES (
    v_order, v_customer, 'confirmed', 'Test general pickup', 10.78123, 106.69123,
    'Test delivery', 10.89, 106.70, 'TEST-GEN-' || v_order::text
  );
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;
  UPDATE public.orders SET status = 'picking_up', pickup_arrived_at = v_anchor + interval '1 minute'
  WHERE id = v_order;
  UPDATE public.orders SET status = 'delivering', actual_picked_up_at = v_anchor + interval '5 minutes',
    pickup_handoff = jsonb_build_object('confirmed_at', clock_timestamp(), 'driver_id', v_driver, 'customer_id', v_customer)
  WHERE id = v_order;
  IF (SELECT count(*) FROM private.warehouse_pickup_samples
      WHERE order_id = v_order AND warehouse_key = 'loc:10.7812,106.6912'
        AND sample_source = 'observed'
        AND collected_at - arrived_at = interval '4 minutes') <> 1
    THEN RAISE EXCEPTION 'General pickup location did not record observed sample'; END IF;
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (
    id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code
  ) VALUES (
    v_order, v_customer, 'confirmed', 'Test warehouse', v_warehouse_1_lat, v_warehouse_1_lng,
    'Test delivery', 10.89, 106.70, 'TEST-WH-' || v_order::text
  );
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;
  v_snapshot := jsonb_build_object(
    'calculation_mode', 'assignment_once_v1', 'driver_id', v_driver, 'phase', 'fixed',
    'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 7, 'remaining_minutes', 7, 'pickup_minutes', 1, 'handoff_minutes', 5,
    'pickup_duration_source', 'warehouse_pickup_regression_v1',
    'initial_predicted_at', v_anchor + interval '7 minutes',
    'predicted_at', v_anchor + interval '7 minutes'
  );
  IF public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snapshot)
    IS DISTINCT FROM v_snapshot THEN RAISE EXCEPTION 'Short learned ETA was not saved'; END IF;

  UPDATE public.orders SET status = 'picking_up', pickup_arrived_at = v_anchor + interval '1 minute'
  WHERE id = v_order;
  UPDATE public.orders SET status = 'delivering', actual_picked_up_at = v_anchor + interval '6 minutes',
    pickup_handoff = jsonb_build_object('confirmed_at', clock_timestamp(), 'driver_id', v_driver, 'customer_id', v_customer)
  WHERE id = v_order;
  UPDATE public.orders SET actual_picked_up_at = actual_picked_up_at WHERE id = v_order;
  IF (SELECT count(*) FROM private.warehouse_pickup_samples
      WHERE order_id = v_order AND sample_source = 'observed'
        AND collected_at - arrived_at = interval '5 minutes') <> 1
    THEN RAISE EXCEPTION 'Collection did not record exactly one real sample'; END IF;

  -- Replace the trigger test sample with two known means to verify the learned peak effect.
  DELETE FROM private.warehouse_pickup_samples
  WHERE warehouse_key = 'warehouse_1' AND sample_source = 'observed';
  INSERT INTO private.warehouse_pickup_samples (
    warehouse_key, sample_source, order_id, assigned_at, arrived_at, collected_at
  )
  SELECT 'warehouse_1', 'observed', v_order, sample.arrived_at - interval '1 minute',
    sample.arrived_at, sample.arrived_at + sample.wait_time
  FROM (VALUES
    (v_off_peak - interval '1 day', interval '5 minutes'),
    (v_off_peak - interval '2 days', interval '6 minutes'),
    (v_off_peak - interval '3 days', interval '7 minutes'),
    (v_peak - interval '1 day', interval '11 minutes'),
    (v_peak - interval '2 days', interval '13 minutes')
  ) AS sample(arrived_at, wait_time);
  SELECT * INTO STRICT v_check FROM public.predict_warehouse_pickup_minutes(
    v_warehouse_1_lat, v_warehouse_1_lng, v_peak);
  IF v_check.pickup_minutes <> 12 OR v_check.sample_source <> 'observed'
    OR v_check.sample_count <> 5 THEN RAISE EXCEPTION 'Peak fit ignored real samples'; END IF;
  SELECT * INTO STRICT v_check FROM public.predict_warehouse_pickup_minutes(
    v_warehouse_1_lat, v_warehouse_1_lng, v_off_peak);
  IF v_check.pickup_minutes <> 6 THEN RAISE EXCEPTION 'Off-peak fit ignored real samples'; END IF;

  IF has_function_privilege('authenticated',
    'public.predict_warehouse_pickup_minutes(double precision,double precision,timestamptz)', 'EXECUTE')
    OR has_table_privilege('authenticated', 'private.warehouse_pickup_samples', 'SELECT')
    THEN RAISE EXCEPTION 'Warehouse samples or prediction exposed to app role'; END IF;
END;
$$;

SET LOCAL ROLE service_role;
SELECT * FROM public.predict_warehouse_pickup_minutes(10.89104, 106.70141, now());
RESET ROLE;
SELECT 'warehouse pickup duration regression passed; fixtures roll back' AS result;
ROLLBACK;
