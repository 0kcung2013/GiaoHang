-- Warehouse pickup samples survive assignment changes on the order.
CREATE TABLE private.warehouse_pickup_samples (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  warehouse_key text NOT NULL CHECK (warehouse_key IN ('warehouse_1', 'warehouse_2')),
  sample_source text NOT NULL CHECK (sample_source IN ('synthetic', 'observed')),
  order_id uuid REFERENCES public.orders(id) ON DELETE CASCADE,
  assigned_at timestamptz,
  arrived_at timestamptz NOT NULL,
  collected_at timestamptz NOT NULL,
  CHECK (
    (sample_source = 'synthetic' AND order_id IS NULL AND assigned_at IS NULL)
    OR (sample_source = 'observed' AND order_id IS NOT NULL
      AND assigned_at IS NOT NULL AND arrived_at >= assigned_at)
  ),
  CHECK (collected_at > arrived_at AND collected_at <= arrived_at + interval '60 minutes'),
  UNIQUE (order_id, assigned_at)
);

CREATE INDEX warehouse_pickup_samples_recent_idx
  ON private.warehouse_pickup_samples (warehouse_key, sample_source, arrived_at DESC);

ALTER TABLE private.warehouse_pickup_samples ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.warehouse_pickup_samples FROM PUBLIC, anon, authenticated;
GRANT SELECT ON private.warehouse_pickup_samples TO service_role;
GRANT USAGE ON SCHEMA private TO service_role;

CREATE FUNCTION private.warehouse_pickup_key(p_lat double precision, p_lng double precision)
RETURNS text
LANGUAGE sql IMMUTABLE STRICT SET search_path = ''
AS $$
  SELECT CASE
    WHEN abs(p_lat - 10.8909426410856) <= 0.000001
      AND abs(p_lng - 106.701318121305) <= 0.000001 THEN 'warehouse_1'
    WHEN abs(p_lat - 10.89104) <= 0.000001
      AND abs(p_lng - 106.70141) <= 0.000001 THEN 'warehouse_2'
  END;
$$;
REVOKE ALL ON FUNCTION private.warehouse_pickup_key(double precision, double precision)
  FROM PUBLIC, anon, authenticated;

CREATE FUNCTION private.capture_warehouse_pickup_sample()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_warehouse text := private.warehouse_pickup_key(NEW.pickup_lat, NEW.pickup_lng);
  v_assigned timestamptz := (NEW.delivery_eta->>'assigned_at')::timestamptz;
BEGIN
  IF v_warehouse IS NOT NULL
    AND NEW.driver_id IS NOT NULL
    AND NEW.driver_id = OLD.driver_id
    AND NEW.pickup_arrived_at >= v_assigned
    AND NEW.actual_picked_up_at > NEW.pickup_arrived_at
    AND NEW.actual_picked_up_at <= NEW.pickup_arrived_at + interval '60 minutes'
  THEN
    INSERT INTO private.warehouse_pickup_samples (
      warehouse_key, sample_source, order_id, assigned_at, arrived_at, collected_at
    ) VALUES (
      v_warehouse, 'observed', NEW.id, v_assigned, NEW.pickup_arrived_at, NEW.actual_picked_up_at
    ) ON CONFLICT (order_id, assigned_at) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.capture_warehouse_pickup_sample() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER warehouse_pickup_sample_after_collection
AFTER UPDATE OF actual_picked_up_at ON public.orders
FOR EACH ROW
WHEN (OLD.actual_picked_up_at IS NULL AND NEW.actual_picked_up_at IS NOT NULL)
EXECUTE FUNCTION private.capture_warehouse_pickup_sample();

-- Each warehouse gets 12 sample swipes at noon and 12 at 18:00 local time.
-- Symmetric variation keeps the demo centered at 3 and 10 minutes.
INSERT INTO private.warehouse_pickup_samples (warehouse_key, sample_source, arrived_at, collected_at)
SELECT warehouse.key, 'synthetic', sample.arrived_at,
  sample.arrived_at + make_interval(secs => warehouse.center_seconds + (day.number % 3 - 1) * 30)
FROM (VALUES ('warehouse_1', 180), ('warehouse_2', 600)) AS warehouse(key, center_seconds)
CROSS JOIN generate_series(0, 11) AS day(number)
CROSS JOIN (VALUES (12), (18)) AS hour(number)
CROSS JOIN LATERAL (
  SELECT timestamptz '2026-11-25 00:00:00+07'
    + make_interval(days => day.number, hours => hour.number) AS arrived_at
) AS sample;

CREATE FUNCTION private.warehouse_pickup_peak(p_at timestamptz)
RETURNS integer
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT (extract(hour FROM p_at AT TIME ZONE 'Asia/Ho_Chi_Minh')
    IN (7, 8, 17, 18))::integer;
$$;
REVOKE ALL ON FUNCTION private.warehouse_pickup_peak(timestamptz) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION private.warehouse_pickup_key(double precision, double precision),
  private.warehouse_pickup_peak(timestamptz) TO service_role;

-- Least-squares regression for a binary peak-hour feature.
-- Each fit uses up to 200 recent samples for one warehouse and one source.
CREATE FUNCTION public.predict_warehouse_pickup_minutes(
  p_lat double precision, p_lng double precision, p_expected_arrival timestamptz
)
RETURNS TABLE (pickup_minutes integer, sample_source text, sample_count bigint)
LANGUAGE sql STABLE SET search_path = ''
AS $$
  WITH warehouse AS (
    SELECT private.warehouse_pickup_key(p_lat, p_lng) AS key
  ),
  observed AS (
    SELECT found.* FROM warehouse
    CROSS JOIN LATERAL (
      SELECT samples.arrived_at, samples.collected_at
      FROM private.warehouse_pickup_samples AS samples
      WHERE samples.warehouse_key = warehouse.key AND samples.sample_source = 'observed'
      ORDER BY samples.arrived_at DESC
      LIMIT 200
    ) AS found
  ),
  training_source AS (
    SELECT CASE WHEN count(*) >= 5 THEN 'observed' ELSE 'synthetic' END AS name
    FROM observed
  ),
  training AS (
    SELECT observed.* FROM observed, training_source WHERE training_source.name = 'observed'
    UNION ALL
    SELECT samples.arrived_at, samples.collected_at
    FROM private.warehouse_pickup_samples AS samples, warehouse, training_source
    WHERE samples.warehouse_key = warehouse.key
      AND samples.sample_source = 'synthetic' AND training_source.name = 'synthetic'
  ),
  features AS (
    SELECT (extract(epoch FROM collected_at - arrived_at) / 60)::double precision AS minutes,
      private.warehouse_pickup_peak(arrived_at)::double precision AS peak
    FROM training
  ),
  model AS (
    SELECT count(*) AS sample_count, avg(minutes) AS mean_minutes,
      regr_intercept(minutes, peak) AS intercept, regr_slope(minutes, peak) AS slope,
      count(*) FILTER (WHERE peak = 0) AS off_peak_count,
      count(*) FILTER (WHERE peak = 1) AS peak_count
    FROM features
  )
  SELECT greatest(1, least(60, round(CASE
    WHEN model.off_peak_count >= 2 AND model.peak_count >= 2 THEN
      model.intercept + model.slope * private.warehouse_pickup_peak(p_expected_arrival)
    ELSE model.mean_minutes
  END)::integer)), training_source.name, model.sample_count
  FROM model, training_source
  WHERE model.sample_count > 0 AND p_expected_arrival IS NOT NULL;
$$;

REVOKE ALL ON FUNCTION public.predict_warehouse_pickup_minutes(
  double precision, double precision, timestamptz
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.predict_warehouse_pickup_minutes(
  double precision, double precision, timestamptz
) TO service_role;

-- Accept the learned pickup allowance while retaining the previous rollout floor.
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
