-- Mở rộng thu mẫu thời gian chờ lấy hàng cho mọi đơn hợp lệ, giữ nguyên 2 kho demo.
ALTER TABLE private.warehouse_pickup_samples
  DROP CONSTRAINT IF EXISTS warehouse_pickup_samples_warehouse_key_check;

ALTER TABLE private.warehouse_pickup_samples
  ADD CONSTRAINT warehouse_pickup_samples_warehouse_key_check
  CHECK (
    warehouse_key IN ('warehouse_1', 'warehouse_2')
    OR warehouse_key ~ '^loc:-?[0-9]+\.[0-9]{4},-?[0-9]+\.[0-9]{4}$'
  );

CREATE INDEX IF NOT EXISTS warehouse_pickup_samples_observed_recent_idx
  ON private.warehouse_pickup_samples (arrived_at DESC)
  WHERE sample_source = 'observed';

CREATE OR REPLACE FUNCTION private.warehouse_pickup_key(
  p_lat double precision,
  p_lng double precision
)
RETURNS text
LANGUAGE sql IMMUTABLE STRICT SET search_path = ''
AS $$
  SELECT CASE
    WHEN NOT (p_lat BETWEEN -90 AND 90 AND p_lng BETWEEN -180 AND 180) THEN NULL
    WHEN abs(p_lat - 10.8909426410856) <= 0.000001
      AND abs(p_lng - 106.701318121305) <= 0.000001 THEN 'warehouse_1'
    WHEN abs(p_lat - 10.89104) <= 0.000001
      AND abs(p_lng - 106.70141) <= 0.000001 THEN 'warehouse_2'
    ELSE 'loc:' || to_char(round(p_lat::numeric, 4), 'FM990.0000')
         || ',' || to_char(round(p_lng::numeric, 4), 'FM990.0000')
  END;
$$;

CREATE OR REPLACE FUNCTION public.predict_warehouse_pickup_minutes(
  p_lat double precision,
  p_lng double precision,
  p_expected_arrival timestamptz
)
RETURNS TABLE (pickup_minutes integer, sample_source text, sample_count bigint)
LANGUAGE sql STABLE SET search_path = ''
AS $$
  WITH warehouse AS (
    SELECT private.warehouse_pickup_key(p_lat, p_lng) AS key
  ),
  local_observed AS (
    SELECT found.* FROM warehouse
    CROSS JOIN LATERAL (
      SELECT samples.arrived_at, samples.collected_at
      FROM private.warehouse_pickup_samples AS samples
      WHERE warehouse.key IS NOT NULL
        AND samples.warehouse_key = warehouse.key
        AND samples.sample_source = 'observed'
      ORDER BY samples.arrived_at DESC
      LIMIT 200
    ) AS found
  ),
  global_observed AS (
    SELECT samples.arrived_at, samples.collected_at
    FROM private.warehouse_pickup_samples AS samples
    WHERE samples.sample_source = 'observed'
    ORDER BY samples.arrived_at DESC
    LIMIT 200
  ),
  counts AS (
    SELECT
      (SELECT count(*) FROM local_observed) AS local_count,
      (SELECT count(*) FROM global_observed) AS global_count,
      (SELECT key FROM warehouse) AS warehouse_key
  ),
  training_source AS (
    SELECT CASE
      WHEN counts.warehouse_key IS NULL THEN NULL
      WHEN counts.local_count >= 5 THEN 'observed'
      WHEN counts.warehouse_key IN ('warehouse_1', 'warehouse_2') THEN 'synthetic'
      WHEN counts.global_count >= 5 THEN 'observed_global'
      ELSE NULL
    END AS name
    FROM counts
  ),
  training AS (
    SELECT local_observed.* FROM local_observed, training_source
    WHERE training_source.name = 'observed'
    UNION ALL
    SELECT samples.arrived_at, samples.collected_at
    FROM private.warehouse_pickup_samples AS samples, warehouse, training_source
    WHERE training_source.name = 'synthetic'
      AND samples.warehouse_key = warehouse.key
      AND samples.sample_source = 'synthetic'
    UNION ALL
    SELECT global_observed.* FROM global_observed, training_source
    WHERE training_source.name = 'observed_global'
  ),
  features AS (
    SELECT
      (extract(epoch FROM collected_at - arrived_at) / 60)::double precision AS minutes,
      private.warehouse_pickup_peak(arrived_at)::double precision AS peak
    FROM training
  ),
  model AS (
    SELECT
      count(*) AS sample_count,
      avg(minutes) AS mean_minutes,
      regr_intercept(minutes, peak) AS intercept,
      regr_slope(minutes, peak) AS slope,
      count(*) FILTER (WHERE peak = 0) AS off_peak_count,
      count(*) FILTER (WHERE peak = 1) AS peak_count
    FROM features
  )
  SELECT
    greatest(1, least(60, round(CASE
      WHEN model.off_peak_count >= 2 AND model.peak_count >= 2 THEN
        model.intercept + model.slope * private.warehouse_pickup_peak(p_expected_arrival)
      ELSE model.mean_minutes
    END)::integer)),
    training_source.name,
    model.sample_count
  FROM model, training_source
  WHERE training_source.name IS NOT NULL
    AND model.sample_count > 0
    AND p_expected_arrival IS NOT NULL;
$$;

-- Nạp lại các đơn hợp lệ đã lấy hàng trước đó để mô hình có dữ liệu thực tế ngay.
INSERT INTO private.warehouse_pickup_samples (
  warehouse_key, sample_source, order_id, assigned_at, arrived_at, collected_at
)
SELECT
  private.warehouse_pickup_key(o.pickup_lat, o.pickup_lng),
  'observed',
  o.id,
  (o.delivery_eta->>'assigned_at')::timestamptz,
  o.pickup_arrived_at,
  o.actual_picked_up_at
FROM public.orders AS o
WHERE o.driver_id IS NOT NULL
  AND private.warehouse_pickup_key(o.pickup_lat, o.pickup_lng) IS NOT NULL
  AND (o.delivery_eta->>'assigned_at') IS NOT NULL
  AND o.pickup_arrived_at >= (o.delivery_eta->>'assigned_at')::timestamptz
  AND o.actual_picked_up_at > o.pickup_arrived_at
  AND o.actual_picked_up_at <= o.pickup_arrived_at + interval '60 minutes'
ON CONFLICT (order_id, assigned_at) DO NOTHING;
