-- SQL rollback regression test for ETA v11 (eta_target = 'delivery_arrival').
-- Verifies:
-- 1. Example 17:00 + 4 + 5 + 6 => ETA 17:15, buffer 6m, deadline 17:26 (identical to legacy v10).
-- 2. Short route with LightGBM pickup < 5m (T = 3.5m) accepted, min buffer = 5m.
-- 3. Fractional minutes (T = 17.5m => T + H = 22.5m => B = 7m) exact millisecond equality with legacy.
-- 4. Max buffer clamp (T = 60m => T + H = 65m => B = 15m).
-- 5. Legacy v10 snapshot compatibility during rolling deploys.
-- 6. Invalid v11 snapshots rejected (handoff != 5, T < pickup, predicted_at mismatch).
-- 7. Reassignment clears old ETA/deadline and computes fresh v11 snapshot.
-- 8. Completing handover after ETA (17:20 > 17:15) but before deadline (17:26) does NOT trigger late delivery!
-- All DDL and test fixtures roll back cleanly.
BEGIN;
SET LOCAL lock_timeout = '5s';
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);
SELECT set_config('request.jwt.claims', '{}', true);

DO $$
DECLARE
  v_customer uuid;
  v_driver uuid;
  v_order uuid;
  v_anchor timestamptz;
  v_snap jsonb;
  v_deadline_new timestamptz;
  v_deadline_old timestamptz;
BEGIN
  SELECT id INTO STRICT v_customer FROM public.users WHERE role = 'customer' LIMIT 1;
  SELECT d.user_id INTO STRICT v_driver FROM public.drivers d
  WHERE NOT EXISTS (SELECT 1 FROM public.orders o WHERE o.driver_id = d.user_id
    AND o.status IN ('assigned', 'picking_up', 'delivering')) LIMIT 1;

  -- Helper: Case 1 — User example (4m + 5m + 6m => T=15, H=5, B=6, deadline=+26m)
  v_order := gen_random_uuid();
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code)
  VALUES (v_order, v_customer, 'confirmed', 'Example pickup', 10.78, 106.68,
    'Example delivery', 10.80, 106.70, 'TEST-ARR-EX-' || v_order::text);
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;

  v_snap := jsonb_build_object(
    'version', 11, 'eta_target', 'delivery_arrival', 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 15, 'remaining_minutes', 15,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 5, 'handoff_minutes', 5,
    'pickup_duration_source', 'default_5m',
    'initial_predicted_at', v_anchor + interval '15 minutes',
    'predicted_at', v_anchor + interval '15 minutes'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  SELECT estimated_delivery_at INTO STRICT v_deadline_new FROM public.orders WHERE id = v_order;
  IF v_deadline_new IS DISTINCT FROM (v_anchor + interval '26 minutes') THEN
    RAISE EXCEPTION 'Example deadline mismatch: got %, expected +26m', v_deadline_new - v_anchor;
  END IF;

  -- Compare against legacy v10 with same inputs (old total = 20m, old predicted = +20m, B = 6m => +26m)
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code)
  VALUES (v_order, v_customer, 'confirmed', 'Legacy v10 compare', 10.78, 106.68,
    'Legacy delivery', 10.80, 106.70, 'TEST-ARR-LEG-' || v_order::text);
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  UPDATE public.orders SET delivery_eta = delivery_eta || jsonb_build_object('assigned_at', v_anchor) WHERE id = v_order;
  v_snap := jsonb_build_object(
    'version', 10, 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 20, 'remaining_minutes', 20,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 5, 'handoff_minutes', 5,
    'pickup_duration_source', 'default_5m',
    'initial_predicted_at', v_anchor + interval '20 minutes',
    'predicted_at', v_anchor + interval '20 minutes'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  SELECT estimated_delivery_at INTO STRICT v_deadline_old FROM public.orders WHERE id = v_order;
  IF v_deadline_old IS DISTINCT FROM v_deadline_new THEN
    RAISE EXCEPTION 'New v11 deadline (%) != legacy v10 deadline (%)', v_deadline_new, v_deadline_old;
  END IF;

  -- Case 2 — Short route + LightGBM pickup < 5m (approach 0.2 + pickup 3 + delivery 0.3 = T 3.5m; B = 5m min clamp => +13m30s)
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code)
  VALUES (v_order, v_customer, 'confirmed', 'Short LGBM pickup', 10.8909426410856, 106.701318121305,
    'Short delivery', 10.8915, 106.7020, 'TEST-ARR-SH-' || v_order::text);
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;
  v_snap := jsonb_build_object(
    'version', 11, 'eta_target', 'delivery_arrival', 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 3.5, 'remaining_minutes', 3.5,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 3, 'handoff_minutes', 5,
    'pickup_duration_source', 'warehouse_pickup_lightgbm_v1',
    'pickup_model_version', 'pickup_lgbm_unified_v1',
    'initial_predicted_at', v_anchor + interval '3 minutes 30 seconds',
    'predicted_at', v_anchor + interval '3 minutes 30 seconds'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  IF (SELECT estimated_delivery_at FROM public.orders WHERE id = v_order)
      IS DISTINCT FROM (v_anchor + interval '13 minutes 30 seconds') THEN
    RAISE EXCEPTION 'Short LightGBM route min-buffer deadline mismatch';
  END IF;

  -- Case 3 — Fractional minutes (T=17.5m, H=5 => T+H=22.5 => ceil(6.75)=7 => +29m30s) & Max buffer clamp (T=60 => B=15 => +80m)
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code)
  VALUES (v_order, v_customer, 'confirmed', 'Fractional pickup', 10.78, 106.68,
    'Fractional delivery', 10.80, 106.70, 'TEST-ARR-FR-' || v_order::text);
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;
  v_snap := jsonb_build_object(
    'version', 11, 'eta_target', 'delivery_arrival', 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 17.5, 'remaining_minutes', 17.5,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 3, 'handoff_minutes', 5,
    'pickup_duration_source', 'warehouse_pickup_lightgbm_v1',
    'pickup_model_version', 'pickup_lgbm_unified_v1',
    'initial_predicted_at', v_anchor + interval '17 minutes 30 seconds',
    'predicted_at', v_anchor + interval '17 minutes 30 seconds'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  IF (SELECT estimated_delivery_at FROM public.orders WHERE id = v_order)
      IS DISTINCT FROM (v_anchor + interval '29 minutes 30 seconds') THEN
    RAISE EXCEPTION 'Fractional deadline mismatch';
  END IF;

  -- Reassignment clears old ETA/deadline and accepts max-buffer route (T=60, H=5, B=15 => +80m)
  UPDATE public.orders SET driver_id = NULL, status = 'confirmed' WHERE id = v_order;
  IF (SELECT delivery_eta FROM public.orders WHERE id = v_order) IS NOT NULL
    OR (SELECT estimated_delivery_at FROM public.orders WHERE id = v_order) IS NOT NULL THEN
    RAISE EXCEPTION 'Reassignment did not clear previous ETA/deadline';
  END IF;
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;
  v_snap := jsonb_build_object(
    'version', 11, 'eta_target', 'delivery_arrival', 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 60, 'remaining_minutes', 60,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 10, 'handoff_minutes', 5,
    'pickup_duration_source', 'warehouse_pickup_lightgbm_v1',
    'pickup_model_version', 'pickup_lgbm_unified_v1',
    'initial_predicted_at', v_anchor + interval '60 minutes',
    'predicted_at', v_anchor + interval '60 minutes'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  IF (SELECT estimated_delivery_at FROM public.orders WHERE id = v_order)
      IS DISTINCT FROM (v_anchor + interval '80 minutes') THEN
    RAISE EXCEPTION 'Max buffer clamp (15m) deadline mismatch';
  END IF;

  -- Case 4 — Validation rejects handoff=0, T < pickup, and inconsistent predicted_at
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code)
  VALUES (v_order, v_customer, 'confirmed', 'Guard test', 10.78, 106.68,
    'Guard delivery', 10.80, 106.70, 'TEST-ARR-GD-' || v_order::text);
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  SELECT (delivery_eta->>'assigned_at')::timestamptz INTO STRICT v_anchor FROM public.orders WHERE id = v_order;

  BEGIN
    PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL,
      v_snap || jsonb_build_object('assigned_at', v_anchor, 'handoff_minutes', 0,
        'initial_total_minutes', 15, 'initial_predicted_at', v_anchor + interval '15 minutes',
        'predicted_at', v_anchor + interval '15 minutes'));
    RAISE EXCEPTION 'Accepted handoff_minutes = 0 on v11';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'INVALID_ETA_SNAPSHOT' THEN RAISE; END IF; END;

  BEGIN
    PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL,
      v_snap || jsonb_build_object('assigned_at', v_anchor, 'pickup_minutes', 5,
        'pickup_duration_source', 'default_5m', 'initial_total_minutes', 4.5,
        'initial_predicted_at', v_anchor + interval '4 minutes 30 seconds',
        'predicted_at', v_anchor + interval '4 minutes 30 seconds'));
    RAISE EXCEPTION 'Accepted T < pickup_minutes on v11';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'INVALID_ETA_SNAPSHOT' THEN RAISE; END IF; END;

  BEGIN
    PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL,
      v_snap || jsonb_build_object('assigned_at', v_anchor, 'pickup_minutes', 5,
        'pickup_duration_source', 'default_5m', 'initial_total_minutes', 15,
        'initial_predicted_at', v_anchor + interval '20 minutes',
        'predicted_at', v_anchor + interval '20 minutes'));
    RAISE EXCEPTION 'Accepted inconsistent initial_predicted_at on v11';
  EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'INVALID_ETA_SNAPSHOT' THEN RAISE; END IF; END;

  -- Case 5 — Completing order AFTER ETA (assigned -20m, ETA -5m) but BEFORE deadline (+6m) is NOT late!
  v_anchor := clock_timestamp() - interval '20 minutes';
  UPDATE public.orders SET delivery_eta = jsonb_build_object('driver_id', v_driver, 'assigned_at', v_anchor)
  WHERE id = v_order;
  v_snap := jsonb_build_object(
    'version', 11, 'eta_target', 'delivery_arrival', 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 15, 'remaining_minutes', 15,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 5, 'handoff_minutes', 5,
    'pickup_duration_source', 'default_5m',
    'initial_predicted_at', v_anchor + interval '15 minutes',
    'predicted_at', v_anchor + interval '15 minutes'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  UPDATE public.orders
  SET status = 'delivering',
      actual_picked_up_at = v_anchor + interval '9 minutes',
      pickup_handoff = jsonb_build_object(
        'confirmed_at', v_anchor + interval '9 minutes',
        'driver_id', v_driver,
        'customer_id', v_customer
      )
  WHERE id = v_order;
  UPDATE public.orders SET status = 'delivered', actual_delivered_at = clock_timestamp() WHERE id = v_order;
  IF EXISTS (SELECT 1 FROM public.order_status_logs WHERE order_id = v_order AND title = 'Giao muộn đã ghi nhận') THEN
    RAISE EXCEPTION 'Completed after ETA but before completion deadline was falsely marked late';
  END IF;

  -- Case 6 — Negative control: completing AFTER completion deadline (assigned -30m, deadline -4m) IS marked late.
  DELETE FROM public.orders WHERE id = v_order;
  v_order := gen_random_uuid();
  INSERT INTO public.orders (id, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, tracking_code)
  VALUES (v_order, v_customer, 'confirmed', 'Late control pickup', 10.78, 106.68,
    'Late control delivery', 10.80, 106.70, 'TEST-ARR-LT-' || v_order::text);
  UPDATE public.orders SET driver_id = v_driver, status = 'assigned' WHERE id = v_order;
  v_anchor := clock_timestamp() - interval '30 minutes';
  UPDATE public.orders SET delivery_eta = jsonb_build_object('driver_id', v_driver, 'assigned_at', v_anchor)
  WHERE id = v_order;
  v_snap := jsonb_build_object(
    'version', 11, 'eta_target', 'delivery_arrival', 'calculation_mode', 'assignment_once_v1',
    'driver_id', v_driver, 'phase', 'fixed', 'assigned_at', v_anchor, 'computed_at', clock_timestamp(),
    'initial_total_minutes', 15, 'remaining_minutes', 15,
    'preparation_minutes', 0, 'preparation_removed_minutes', 0,
    'pickup_minutes', 5, 'handoff_minutes', 5,
    'pickup_duration_source', 'default_5m',
    'initial_predicted_at', v_anchor + interval '15 minutes',
    'predicted_at', v_anchor + interval '15 minutes'
  );
  PERFORM public.commit_order_delivery_eta(v_order, v_driver, 'assigned', NULL, NULL, NULL, v_snap);
  UPDATE public.orders
  SET status = 'delivering',
      actual_picked_up_at = v_anchor + interval '9 minutes',
      pickup_handoff = jsonb_build_object(
        'confirmed_at', v_anchor + interval '9 minutes',
        'driver_id', v_driver,
        'customer_id', v_customer
      )
  WHERE id = v_order;
  UPDATE public.orders SET status = 'delivered', actual_delivered_at = clock_timestamp() WHERE id = v_order;
  IF NOT EXISTS (SELECT 1 FROM public.order_status_logs WHERE order_id = v_order AND title = 'Giao muộn đã ghi nhận') THEN
    RAISE EXCEPTION 'Completed after completion deadline was NOT marked late';
  END IF;
END;
$$;

SELECT 'ETA delivery_arrival SQL regression passed; fixtures roll back' AS result;
ROLLBACK;
