-- Regression test for unified LightGBM pickup duration registry, stable keys,
-- ETA commit validation (ordinary + demo), adaptive 30% [5..15m] deadline,
-- atomic rollback, and least-privilege trainer role. All fixtures roll back.
BEGIN;
SET LOCAL lock_timeout = '5s';
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);
SELECT set_config('request.jwt.claims', '{}', true);

DO $$
DECLARE
  v_customer uuid;
  v_driver uuid;
  v_order uuid := gen_random_uuid();
  v_anchor timestamptz;
  v_snapshot jsonb;
  v_saved jsonb;
  v_active record;
  v_pub jsonb;
  v_rb jsonb;
  v_biz_a uuid := '11111111-1111-1111-1111-111111111111';
  v_biz_b uuid := '22222222-2222-2222-2222-222222222222';
BEGIN
  -- 1. Active unified LightGBM model exists with the two demo warehouses.
  SELECT * INTO STRICT v_active FROM public.get_active_pickup_duration_model();
  IF v_active.version IS NULL
    OR NOT (v_active.artifact->'locations' ? 'warehouse_1')
    OR NOT (v_active.artifact->'locations' ? 'warehouse_2') THEN
    RAISE EXCEPTION 'Active LightGBM pickup model missing expected demo warehouses';
  END IF;

  -- 2. Stable location keys prevent merging neighboring businesses.
  IF private.warehouse_pickup_key(10.8909426410856, 106.701318121305, v_biz_a) <> 'warehouse_1' THEN
    RAISE EXCEPTION 'warehouse_1 did not take priority';
  END IF;
  IF private.warehouse_pickup_key(10.78495, 106.66845, v_biz_a)
      <> 'biz:11111111-1111-1111-1111-111111111111@10.7850,106.6685' THEN
    RAISE EXCEPTION 'Business key rounding mismatch';
  END IF;
  IF private.warehouse_pickup_key(10.78495, 106.66845, v_biz_a)
      = private.warehouse_pickup_key(10.78495, 106.66845, v_biz_b) THEN
    RAISE EXCEPTION 'Neighboring businesses were merged';
  END IF;
  IF private.warehouse_pickup_key(10.78495, 106.66845, NULL) <> 'loc:10.7850,106.6685' THEN
    RAISE EXCEPTION 'Non-business loc key mismatch';
  END IF;

  -- 3. Ordinary order accepts short LightGBM ETA (<10m) and keeps adaptive 30% [5..15m] deadline.
  SELECT id INTO STRICT v_customer FROM public.users WHERE role = 'customer' LIMIT 1;
  SELECT d.user_id INTO STRICT v_driver FROM public.drivers d
  WHERE NOT EXISTS (SELECT 1 FROM public.orders o WHERE o.driver_id = d.user_id
    AND o.status IN ('assigned', 'picking_up', 'delivering')) LIMIT 1;

  INSERT INTO public.orders (
    id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code
  ) VALUES (
    v_order, v_customer, 'confirmed', 'Ordinary LightGBM pickup test',
    10.8909426410856, 106.701318121305,
    'Test delivery', 10.8867, 106.6968, 'TEST-LGBM-ORD-' || v_order::text
  );
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;

  v_snapshot := jsonb_build_object(
    'version', 10, 'calculation_mode', 'assignment_once_v1', 'driver_id', v_driver,
    'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 8.5, 'remaining_minutes', 8.5,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 3, 'handoff_minutes', 5,
    'pickup_duration_source', 'warehouse_pickup_lightgbm_v1',
    'pickup_model_version', v_active.version,
    'pickup_sample_source', 'synthetic', 'pickup_sample_count', 24,
    'initial_predicted_at', v_anchor + interval '8 minutes 30 seconds',
    'predicted_at', v_anchor + interval '8 minutes 30 seconds'
  );
  v_saved := public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snapshot);
  IF v_saved IS DISTINCT FROM v_snapshot THEN
    RAISE EXCEPTION 'Ordinary order LightGBM short ETA (<10m) was not saved';
  END IF;
  IF (SELECT estimated_delivery_at FROM public.orders WHERE id = v_order)
      IS DISTINCT FROM (v_anchor + interval '13 minutes 30 seconds') THEN
    RAISE EXCEPTION 'Adaptive 30%% [5..15m] deadline was altered';
  END IF;

  -- 4. Invalid snapshots are rejected.
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (
    id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code
  ) VALUES (
    v_order, v_customer, 'confirmed', 'Validation guard test',
    10.78, 106.68, 'Test delivery', 10.80, 106.70, 'TEST-LGBM-VAL-' || v_order::text
  );
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;

  BEGIN
    PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL,
      v_snapshot || jsonb_build_object('assigned_at', v_anchor, 'pickup_model_version', NULL));
    RAISE EXCEPTION 'Accepted LightGBM snapshot without model version';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'INVALID_ETA_SNAPSHOT' THEN RAISE; END IF; END;

  BEGIN
    PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL,
      v_snapshot || jsonb_build_object('assigned_at', v_anchor, 'pickup_minutes', 3.5));
    RAISE EXCEPTION 'Accepted non-integer LightGBM pickup_minutes';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'INVALID_ETA_SNAPSHOT' THEN RAISE; END IF; END;

  BEGIN
    PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL,
      v_snapshot || jsonb_build_object('assigned_at', v_anchor, 'pickup_duration_source', 'default_5m',
        'pickup_minutes', 5, 'initial_total_minutes', 9.5, 'remaining_minutes', 9.5));
    RAISE EXCEPTION 'Accepted default_5m snapshot below 10m floor';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'INVALID_ETA_SNAPSHOT' THEN RAISE; END IF; END;

  -- 5. Model versioning, rejected guard, and atomic rollback.
  v_pub := private.publish_pickup_duration_model(
    'pickup_lgbm_test_v2', 'active', true, v_active.artifact, '{}'::jsonb, '{}'::jsonb, NULL
  );
  IF (SELECT version FROM public.get_active_pickup_duration_model()) <> 'pickup_lgbm_test_v2' THEN
    RAISE EXCEPTION 'Model promotion did not activate v2';
  END IF;
  PERFORM private.publish_pickup_duration_model(
    'pickup_lgbm_test_rejected', 'rejected', false, v_active.artifact, '{}'::jsonb, '{}'::jsonb, 'mae_regressed'
  );
  BEGIN
    PERFORM private.activate_pickup_duration_model('pickup_lgbm_test_rejected');
    RAISE EXCEPTION 'Allowed activating rejected model';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'CANNOT_ACTIVATE_REJECTED_MODEL' THEN RAISE; END IF; END;

  v_rb := private.activate_pickup_duration_model(v_active.version);
  IF (SELECT version FROM public.get_active_pickup_duration_model()) <> v_active.version
    OR v_rb->>'previous_version' <> 'pickup_lgbm_test_v2' THEN
    RAISE EXCEPTION 'Atomic rollback failed';
  END IF;

  -- 6. Strict least-privilege boundaries.
  IF has_function_privilege('authenticated', 'public.get_active_pickup_duration_model()', 'EXECUTE')
    OR has_function_privilege('anon', 'public.get_active_pickup_duration_model()', 'EXECUTE')
    OR has_table_privilege('authenticated', 'private.pickup_duration_models', 'SELECT')
    OR has_table_privilege('pickup_model_trainer', 'public.orders', 'SELECT')
    OR has_table_privilege('pickup_model_trainer', 'public.users', 'SELECT')
    OR has_table_privilege('pickup_model_trainer', 'public.drivers', 'SELECT')
    OR has_table_privilege('pickup_model_trainer', 'private.warehouse_pickup_samples', 'SELECT')
    OR has_table_privilege('pickup_model_trainer', 'private.pickup_duration_models', 'SELECT')
    OR NOT has_function_privilege('pickup_model_trainer', 'private.export_pickup_training_samples()', 'EXECUTE')
    OR NOT has_function_privilege('pickup_model_trainer', 'private.get_active_pickup_duration_model_summary()', 'EXECUTE')
    OR NOT has_function_privilege('pickup_model_trainer', 'private.publish_pickup_duration_model(text,text,boolean,jsonb,jsonb,jsonb,text)', 'EXECUTE')
    OR has_function_privilege('pickup_model_trainer', 'private.activate_pickup_duration_model(text)', 'EXECUTE')
  THEN
    RAISE EXCEPTION 'Least-privilege boundary check failed';
  END IF;
END;
$$;

SELECT 'unified LightGBM pickup SQL regression passed; fixtures roll back' AS result;
ROLLBACK;
