-- Allow short ETA snapshots for the two synthetic LightGBM demo warehouses.
CREATE OR REPLACE FUNCTION public.commit_order_delivery_eta(p_order_id uuid, p_driver_id uuid, p_status text, p_pickup_arrived_at timestamp with time zone, p_actual_picked_up_at timestamp with time zone, p_delivery_arrived_at timestamp with time zone, p_snapshot jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE v_order public.orders%ROWTYPE; v_snapshot jsonb;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id=p_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ORDER_NOT_FOUND'; END IF;
  IF v_order.driver_id IS DISTINCT FROM p_driver_id
    OR v_order.status::text NOT IN ('assigned','picking_up','delivering')
    OR p_status NOT IN ('assigned','picking_up','delivering')
    OR (v_order.delivery_eta->>'assigned_at')::timestamptz IS DISTINCT FROM
      (p_snapshot->>'assigned_at')::timestamptz THEN
    RAISE EXCEPTION 'ETA_CONTEXT_CHANGED';
  END IF;
  -- First committed forecast wins, even if later calculations finish out of order.
  IF v_order.delivery_eta->>'calculation_mode'='assignment_once_v1'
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
    OR (p_snapshot->>'computed_at')::timestamptz < clock_timestamp() - interval '2 minutes'
    OR COALESCE((p_snapshot->>'initial_total_minutes')::numeric,-1) < (CASE
      WHEN p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_regression_v1'
        AND private.warehouse_pickup_key(v_order.pickup_lat, v_order.pickup_lng) IS NOT NULL
        AND (p_snapshot->>'handoff_minutes')::numeric = 5
        AND (p_snapshot->>'pickup_minutes')::numeric BETWEEN 1 AND 60
      THEN 5 + (p_snapshot->>'pickup_minutes')::numeric
      WHEN v_order.traffic_demo_key IN ('peak', 'off_peak')
        AND p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_lightgbm_v1'
        AND p_snapshot->>'pickup_model_version' = 'warehouse_pickup_lightgbm_synthetic_v1'
        AND p_snapshot->>'pickup_sample_source' = 'synthetic'
        AND private.warehouse_pickup_key(v_order.pickup_lat, v_order.pickup_lng)
          IN ('warehouse_1', 'warehouse_2')
        AND (p_snapshot->>'handoff_minutes')::numeric = 5
        AND (p_snapshot->>'pickup_minutes')::numeric BETWEEN 1 AND 60
        AND (p_snapshot->>'pickup_minutes')::numeric = trunc((p_snapshot->>'pickup_minutes')::numeric)
      THEN 5 + (p_snapshot->>'pickup_minutes')::numeric
      WHEN v_order.traffic_demo_key = 'off_peak'
        AND p_snapshot->>'pickup_duration_source' = 'warehouse_demo_history'
        AND (p_snapshot->>'pickup_minutes')::numeric = 3
        AND (p_snapshot->>'handoff_minutes')::numeric = 5
      THEN 8
      ELSE 10
    END) THEN
    RAISE EXCEPTION 'INVALID_ETA_SNAPSHOT';
  END IF;
  -- GPS departure can arrive while OSRM is running. Apply it to the original
  -- result without calculating new routes or allowing the response to erase it.
  v_snapshot:=private.apply_fixed_eta_departure(p_snapshot,
    (v_order.delivery_eta->>'departed_at')::timestamptz);
  UPDATE public.orders SET delivery_eta=v_snapshot,
    estimated_delivery_at=(v_snapshot->>'initial_predicted_at')::timestamptz + interval '25 minutes'
  WHERE id=p_order_id;
  INSERT INTO public.order_status_logs(order_id,status,title,description,logged_by)
  VALUES(p_order_id,v_order.status,'Đã xác lập hạn giao',
    'Hạn giao = ETA ban đầu + 25 phút; giữ nguyên khi khởi hành sớm.',p_driver_id);
  RETURN v_snapshot;
END;
$function$;
