-- ETA v11 (eta_target = 'delivery_arrival'):
-- ETA represents expected driver arrival at the delivery point (excludes 5-minute handoff).
-- Completion deadline keeps the exact same value as before:
--   T = approach + pickup + delivery
--   H = handoff_minutes = 5
--   B = min(15, max(5, ceil(0.30 * (T + H))))
--   estimated_delivery_at = initial_predicted_at + H + B
-- Backwards-compatible with legacy v10 snapshots (without eta_target = 'delivery_arrival')
-- during rolling deploys; existing committed snapshots and deadlines are untouched.

CREATE OR REPLACE FUNCTION public.commit_order_delivery_eta(
  p_order_id uuid,
  p_driver_id uuid,
  p_status text,
  p_pickup_arrived_at timestamp with time zone,
  p_actual_picked_up_at timestamp with time zone,
  p_delivery_arrived_at timestamp with time zone,
  p_snapshot jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_order public.orders%ROWTYPE;
  v_snapshot jsonb;
  v_is_arrival_eta boolean;
  v_initial_total numeric;
  v_pickup numeric;
  v_handoff numeric;
  v_min_total numeric;
  v_deadline_basis numeric;
  v_buffer_minutes integer;
  v_deadline_add_minutes integer;
  v_audit_desc text;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ORDER_NOT_FOUND'; END IF;
  IF v_order.driver_id IS DISTINCT FROM p_driver_id
    OR v_order.status::text NOT IN ('assigned', 'picking_up', 'delivering')
    OR p_status NOT IN ('assigned', 'picking_up', 'delivering')
    OR (v_order.delivery_eta->>'assigned_at')::timestamptz IS DISTINCT FROM
      (p_snapshot->>'assigned_at')::timestamptz THEN
    RAISE EXCEPTION 'ETA_CONTEXT_CHANGED';
  END IF;
  -- First committed forecast wins, even if later calculations finish out of order.
  IF v_order.delivery_eta->>'calculation_mode' = 'assignment_once_v1'
    AND v_order.delivery_eta->>'computed_at' IS NOT NULL THEN
    RETURN v_order.delivery_eta;
  END IF;

  IF p_snapshot->>'calculation_mode' IS DISTINCT FROM 'assignment_once_v1'
    OR p_snapshot->>'driver_id' IS DISTINCT FROM p_driver_id::text
    OR p_snapshot->>'phase' IS DISTINCT FROM 'fixed'
    OR p_snapshot->>'computed_at' IS NULL
    OR p_snapshot->>'initial_predicted_at' IS NULL
    OR p_snapshot->>'assigned_at' IS NULL
    OR (p_snapshot->>'computed_at')::timestamptz > clock_timestamp() + interval '30 seconds'
    OR (p_snapshot->>'computed_at')::timestamptz < clock_timestamp() - interval '2 minutes' THEN
    RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
  END IF;

  v_is_arrival_eta := (p_snapshot->>'eta_target' = 'delivery_arrival');
  v_initial_total := COALESCE((p_snapshot->>'initial_total_minutes')::numeric, -1);
  v_pickup := COALESCE((p_snapshot->>'pickup_minutes')::numeric, -1);
  v_handoff := COALESCE((p_snapshot->>'handoff_minutes')::numeric, -1);

  IF v_is_arrival_eta THEN
    -- New ETA v11 contract: initial_total_minutes = T (approach + pickup + delivery),
    -- handoff_minutes = 5 is kept strictly for completion deadline calculation.
    IF v_handoff <> 5
      OR v_pickup < 1 OR v_pickup > 60
      OR v_pickup <> trunc(v_pickup)
      OR COALESCE((p_snapshot->>'preparation_minutes')::numeric, 0) <> 0 THEN
      RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
    END IF;

    IF p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_lightgbm_v1'
      AND length(trim(COALESCE(p_snapshot->>'pickup_model_version', ''))) > 0 THEN
      v_min_total := v_pickup;
    ELSIF p_snapshot->>'pickup_duration_source' = 'default_5m'
      AND v_pickup = 5 THEN
      v_min_total := 5;
    ELSE
      RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
    END IF;

    IF v_initial_total < v_min_total THEN
      RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
    END IF;

    -- Verify initial_predicted_at matches assigned_at + T within 2 seconds.
    IF abs(extract(epoch FROM (
      (p_snapshot->>'initial_predicted_at')::timestamptz
      - ((p_snapshot->>'assigned_at')::timestamptz + make_interval(secs => (v_initial_total * 60)::double precision))
    ))) > 2 THEN
      RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
    END IF;

    v_deadline_basis := v_initial_total + v_handoff;
    v_buffer_minutes := least(15, greatest(5, ceil(v_deadline_basis * 0.30)))::integer;
    v_deadline_add_minutes := v_handoff::integer + v_buffer_minutes;
    v_audit_desc := 'Hạn hoàn thành đơn bằng ETA đến điểm giao cộng 5 phút bàn giao và 30% tổng thời lượng có bàn giao, làm tròn lên trong khoảng 5 đến 15 phút.';
  ELSE
    -- Legacy ETA v10 contract compatibility during rolling deploys:
    -- initial_total_minutes already includes 5 minutes handoff.
    v_min_total := CASE
      WHEN p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_lightgbm_v1'
        AND length(trim(COALESCE(p_snapshot->>'pickup_model_version', ''))) > 0
        AND v_handoff = 5
        AND v_pickup BETWEEN 1 AND 60
        AND v_pickup = trunc(v_pickup)
      THEN 5 + v_pickup
      WHEN p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_regression_v1'
        AND private.warehouse_pickup_key(v_order.pickup_lat, v_order.pickup_lng, v_order.business_owner_id) IS NOT NULL
        AND v_handoff = 5
        AND v_pickup BETWEEN 1 AND 60
      THEN 5 + v_pickup
      WHEN v_order.traffic_demo_key = 'off_peak'
        AND p_snapshot->>'pickup_duration_source' = 'warehouse_demo_history'
        AND v_pickup = 3
        AND v_handoff = 5
      THEN 8
      ELSE 10
    END;

    IF v_initial_total < v_min_total THEN
      RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
    END IF;

    v_buffer_minutes := least(15, greatest(5, ceil(v_initial_total * 0.30)))::integer;
    v_deadline_add_minutes := v_buffer_minutes;
    v_audit_desc := 'Hạn giao bằng ETA ban đầu cộng 30% thời lượng dự kiến, làm tròn lên trong khoảng 5 đến 15 phút.';
  END IF;

  -- GPS departure can arrive while OSRM is running. Apply it to the original
  -- result without calculating new routes or allowing the response to erase it.
  v_snapshot := private.apply_fixed_eta_departure(
    p_snapshot,
    (v_order.delivery_eta->>'departed_at')::timestamptz
  );
  UPDATE public.orders
  SET delivery_eta = v_snapshot,
      estimated_delivery_at = (v_snapshot->>'initial_predicted_at')::timestamptz
        + make_interval(mins => v_deadline_add_minutes)
  WHERE id = p_order_id;
  INSERT INTO public.order_status_logs(order_id, status, title, description, logged_by)
  VALUES (
    p_order_id,
    v_order.status,
    'Đã xác lập hạn giao',
    v_audit_desc,
    p_driver_id
  );
  RETURN v_snapshot;
END;
$function$;
