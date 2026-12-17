-- Unified LightGBM pickup duration model registry, stable location keys,
-- least-privilege training RPCs, and ETA commit validation.
-- Preserves the adaptive delivery deadline rule (30%, clamped 5..15 minutes).

-- 1. Extend location key rules to support stable business-scoped pickup keys
--    (biz:<business_owner_id>@<lat_4dp>,<lng_4dp>) while keeping demo warehouses
--    and tight ~11m non-business loc keys intact.
ALTER TABLE private.warehouse_pickup_samples
  DROP CONSTRAINT IF EXISTS warehouse_pickup_samples_warehouse_key_check;

ALTER TABLE private.warehouse_pickup_samples
  ADD CONSTRAINT warehouse_pickup_samples_warehouse_key_check
  CHECK (
    warehouse_key IN ('warehouse_1', 'warehouse_2')
    OR warehouse_key ~ '^loc:-?[0-9]+\.[0-9]{4},-?[0-9]+\.[0-9]{4}$'
    OR warehouse_key ~ '^biz:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}@-?[0-9]+\.[0-9]{4},-?[0-9]+\.[0-9]{4}$'
  );

CREATE OR REPLACE FUNCTION private.warehouse_pickup_key(
  p_lat double precision,
  p_lng double precision,
  p_business_owner_id uuid
)
RETURNS text
LANGUAGE sql IMMUTABLE SET search_path = ''
AS $$
  SELECT CASE
    WHEN p_lat IS NULL OR p_lng IS NULL
      OR NOT (p_lat BETWEEN -90 AND 90 AND p_lng BETWEEN -180 AND 180) THEN NULL
    WHEN abs(p_lat - 10.8909426410856) <= 0.000001
      AND abs(p_lng - 106.701318121305) <= 0.000001 THEN 'warehouse_1'
    WHEN abs(p_lat - 10.89104) <= 0.000001
      AND abs(p_lng - 106.70141) <= 0.000001 THEN 'warehouse_2'
    WHEN p_business_owner_id IS NOT NULL THEN
      'biz:' || lower(p_business_owner_id::text) || '@'
      || to_char(round(p_lat::numeric, 4), 'FM990.0000')
      || ',' || to_char(round(p_lng::numeric, 4), 'FM990.0000')
    ELSE 'loc:' || to_char(round(p_lat::numeric, 4), 'FM990.0000')
      || ',' || to_char(round(p_lng::numeric, 4), 'FM990.0000')
  END;
$$;

CREATE OR REPLACE FUNCTION private.warehouse_pickup_key(
  p_lat double precision,
  p_lng double precision
)
RETURNS text
LANGUAGE sql IMMUTABLE STRICT SET search_path = ''
AS $$
  SELECT private.warehouse_pickup_key(p_lat, p_lng, NULL::uuid);
$$;

REVOKE ALL ON FUNCTION private.warehouse_pickup_key(double precision, double precision, uuid)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.warehouse_pickup_key(double precision, double precision)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.warehouse_pickup_key(double precision, double precision, uuid),
  private.warehouse_pickup_key(double precision, double precision)
  TO service_role;

CREATE OR REPLACE FUNCTION private.capture_warehouse_pickup_sample()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_warehouse text := private.warehouse_pickup_key(
    NEW.pickup_lat, NEW.pickup_lng, NEW.business_owner_id
  );
  v_assigned timestamptz := (NEW.delivery_eta->>'assigned_at')::timestamptz;
BEGIN
  IF v_warehouse IS NOT NULL
    AND NEW.driver_id IS NOT NULL
    AND NEW.driver_id = OLD.driver_id
    AND v_assigned IS NOT NULL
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

REVOKE ALL ON FUNCTION private.capture_warehouse_pickup_sample()
  FROM PUBLIC, anon, authenticated;

-- 2. Dedicated private model registry for versioned LightGBM pickup models & rollback.
--    Cannot reuse private.warehouse_pickup_samples (per-order sample log) or
--    public.system_settings (SELECT exposed to all authenticated app users).
CREATE TABLE IF NOT EXISTS private.pickup_duration_models (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  version text NOT NULL UNIQUE CHECK (length(trim(version)) > 0),
  schema_version integer NOT NULL DEFAULT 2 CHECK (schema_version >= 2),
  status text NOT NULL CHECK (status IN ('candidate', 'active', 'archived', 'rejected')),
  is_active boolean NOT NULL DEFAULT false,
  artifact jsonb NOT NULL,
  metrics jsonb NOT NULL DEFAULT '{}'::jsonb,
  training_summary jsonb NOT NULL DEFAULT '{}'::jsonb,
  rejection_reason text,
  trained_at timestamptz NOT NULL DEFAULT now(),
  activated_at timestamptz,
  rolled_back_from_version text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK ((is_active AND status = 'active') OR NOT is_active),
  CHECK (
    artifact->>'target' = 'pickup_minutes'
    AND jsonb_typeof(artifact->'locations') = 'object'
    AND length(COALESCE(artifact->>'payload', '')) > 0
  )
);

CREATE UNIQUE INDEX IF NOT EXISTS pickup_duration_models_single_active_idx
  ON private.pickup_duration_models (is_active)
  WHERE is_active;

CREATE INDEX IF NOT EXISTS pickup_duration_models_created_idx
  ON private.pickup_duration_models (created_at DESC);

ALTER TABLE private.pickup_duration_models ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.pickup_duration_models FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON private.pickup_duration_models TO service_role;

-- 3. Dedicated least-privilege role for scheduled Python LightGBM training (NOLOGIN by default;
--    operator grants LOGIN + strong password in Supabase SQL Editor when enabling automation).
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pickup_model_trainer') THEN
    CREATE ROLE pickup_model_trainer NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT;
  END IF;
END;
$$;

GRANT USAGE ON SCHEMA private TO pickup_model_trainer;

-- 4. Server-only RPC (PostgREST callable by service_role only) for Edge Function inference.
CREATE OR REPLACE FUNCTION public.get_active_pickup_duration_model()
RETURNS TABLE (
  version text,
  schema_version integer,
  artifact jsonb,
  trained_at timestamptz,
  activated_at timestamptz
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT
    m.version,
    m.schema_version,
    m.artifact,
    m.trained_at,
    m.activated_at
  FROM private.pickup_duration_models AS m
  WHERE m.is_active = true
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.get_active_pickup_duration_model()
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_active_pickup_duration_model()
  TO service_role;

-- 5. Least-privilege sanitized export RPC for training (zero PII: no names, phones,
--    emails, addresses, or customer/driver IDs).
CREATE OR REPLACE FUNCTION private.export_pickup_training_samples()
RETURNS TABLE (
  sample_id bigint,
  warehouse_key text,
  sample_source text,
  assigned_at timestamptz,
  arrived_at timestamptz,
  collected_at timestamptz,
  expected_arrival_at timestamptz,
  pickup_lat_4dp double precision,
  pickup_lng_4dp double precision,
  is_demo_order boolean,
  is_test_order boolean,
  order_group_hash text
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT
    s.id AS sample_id,
    s.warehouse_key,
    s.sample_source,
    s.assigned_at,
    s.arrived_at,
    s.collected_at,
    CASE
      WHEN o.delivery_eta->>'calculation_mode' = 'assignment_once_v1'
        AND (o.delivery_eta->>'assigned_at')::timestamptz = s.assigned_at
        AND (o.delivery_eta->'approach'->>'travel_minutes') ~ '^[0-9]+(\.[0-9]+)?$'
      THEN s.assigned_at + make_interval(
        secs => (
          COALESCE((o.delivery_eta->>'preparation_minutes')::double precision, 0)
          + COALESCE((o.delivery_eta->>'preparation_removed_minutes')::double precision, 0)
          + (o.delivery_eta->'approach'->>'travel_minutes')::double precision
        ) * 60.0
      )
      ELSE NULL
    END AS expected_arrival_at,
    CASE WHEN o.pickup_lat IS NOT NULL THEN round(o.pickup_lat::numeric, 4)::double precision ELSE NULL END AS pickup_lat_4dp,
    CASE WHEN o.pickup_lng IS NOT NULL THEN round(o.pickup_lng::numeric, 4)::double precision ELSE NULL END AS pickup_lng_4dp,
    (
      o.traffic_demo_key IS NOT NULL
      OR o.delivery_eta->>'traffic_demo_key' IS NOT NULL
    ) AS is_demo_order,
    (
      COALESCE(o.tracking_code, '') ~* '^(TEST|DEMO|QA)-'
    ) AS is_test_order,
    CASE
      WHEN s.order_id IS NOT NULL THEN md5(s.order_id::text)
      ELSE 'synthetic-' || s.id::text
    END AS order_group_hash
  FROM private.warehouse_pickup_samples AS s
  LEFT JOIN public.orders AS o ON o.id = s.order_id
  ORDER BY COALESCE(s.assigned_at, s.arrived_at), s.id;
$$;

REVOKE ALL ON FUNCTION private.export_pickup_training_samples()
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.export_pickup_training_samples()
  TO service_role, pickup_model_trainer;

-- 6. Lightweight summary RPC for daily trigger checks without transferring model binary.
CREATE OR REPLACE FUNCTION private.get_active_pickup_duration_model_summary()
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT jsonb_build_object(
    'version', m.version,
    'schema_version', m.schema_version,
    'trained_at', m.trained_at,
    'activated_at', m.activated_at,
    'metrics', m.metrics,
    'training_summary', m.training_summary,
    'supported_observed_locations', COALESCE((
      SELECT jsonb_agg(k ORDER BY k)
      FROM jsonb_each(m.artifact->'locations') AS loc(k, v)
      WHERE loc.v->>'sample_source' = 'observed'
    ), '[]'::jsonb),
    'observed_sample_count', COALESCE((
      SELECT sum((loc.v->>'sample_count')::integer)
      FROM jsonb_each(m.artifact->'locations') AS loc(k, v)
      WHERE loc.v->>'sample_source' = 'observed'
    ), 0)
  )
  FROM private.pickup_duration_models AS m
  WHERE m.is_active = true
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION private.get_active_pickup_duration_model_summary()
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.get_active_pickup_duration_model_summary()
  TO service_role, pickup_model_trainer;

-- 7. Atomic publish RPC for training pipeline (records active or rejected runs).
CREATE OR REPLACE FUNCTION private.publish_pickup_duration_model(
  p_version text,
  p_status text,
  p_activate boolean,
  p_artifact jsonb,
  p_metrics jsonb DEFAULT '{}'::jsonb,
  p_training_summary jsonb DEFAULT '{}'::jsonb,
  p_rejection_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_row private.pickup_duration_models%ROWTYPE;
BEGIN
  IF p_version IS NULL OR length(trim(p_version)) = 0 THEN
    RAISE EXCEPTION 'INVALID_MODEL_VERSION';
  END IF;
  IF p_activate AND p_status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'ACTIVATE_REQUIRES_ACTIVE_STATUS';
  END IF;

  IF p_activate THEN
    UPDATE private.pickup_duration_models
    SET is_active = false, status = 'archived'
    WHERE is_active = true;
  END IF;

  INSERT INTO private.pickup_duration_models (
    version,
    schema_version,
    status,
    is_active,
    artifact,
    metrics,
    training_summary,
    rejection_reason,
    trained_at,
    activated_at
  ) VALUES (
    trim(p_version),
    COALESCE((p_artifact->>'schema_version')::integer, 2),
    p_status,
    p_activate,
    p_artifact,
    COALESCE(p_metrics, '{}'::jsonb),
    COALESCE(p_training_summary, '{}'::jsonb),
    p_rejection_reason,
    COALESCE((p_artifact->>'trained_at')::timestamptz, now()),
    CASE WHEN p_activate THEN now() ELSE NULL END
  )
  RETURNING * INTO v_row;

  RETURN jsonb_build_object(
    'id', v_row.id,
    'version', v_row.version,
    'status', v_row.status,
    'is_active', v_row.is_active,
    'activated_at', v_row.activated_at
  );
END;
$$;

REVOKE ALL ON FUNCTION private.publish_pickup_duration_model(text, text, boolean, jsonb, jsonb, jsonb, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.publish_pickup_duration_model(text, text, boolean, jsonb, jsonb, jsonb, text)
  TO service_role, pickup_model_trainer;

-- 8. Instant rollback / model switch RPC (service_role only).
CREATE OR REPLACE FUNCTION private.activate_pickup_duration_model(p_version text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_previous text;
  v_target private.pickup_duration_models%ROWTYPE;
BEGIN
  SELECT version INTO v_previous
  FROM private.pickup_duration_models
  WHERE is_active = true
  LIMIT 1;

  SELECT * INTO v_target
  FROM private.pickup_duration_models
  WHERE version = p_version
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'PICKUP_MODEL_NOT_FOUND';
  END IF;

  IF v_target.status = 'rejected' THEN
    RAISE EXCEPTION 'CANNOT_ACTIVATE_REJECTED_MODEL';
  END IF;

  UPDATE private.pickup_duration_models
  SET is_active = false, status = 'archived'
  WHERE is_active = true AND id <> v_target.id;

  UPDATE private.pickup_duration_models
  SET is_active = true,
      status = 'active',
      activated_at = now(),
      rolled_back_from_version = CASE WHEN v_previous IS DISTINCT FROM p_version THEN v_previous ELSE rolled_back_from_version END
  WHERE id = v_target.id
  RETURNING * INTO v_target;

  RETURN jsonb_build_object(
    'version', v_target.version,
    'previous_version', v_previous,
    'activated_at', v_target.activated_at
  );
END;
$$;

REVOKE ALL ON FUNCTION private.activate_pickup_duration_model(text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.activate_pickup_duration_model(text)
  TO service_role;

-- 9. Update commit_order_delivery_eta to accept valid unified LightGBM pickup durations
--    (1..60 integer minutes) on BOTH ordinary and demo orders, while preserving the
--    exact adaptive deadline formula (30% of initial_total_minutes, clamped 5..15 min).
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
    OR (p_snapshot->>'computed_at')::timestamptz < clock_timestamp() - interval '2 minutes'
    OR COALESCE((p_snapshot->>'initial_total_minutes')::numeric, -1) < (CASE
      WHEN p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_lightgbm_v1'
        AND length(trim(COALESCE(p_snapshot->>'pickup_model_version', ''))) > 0
        AND (p_snapshot->>'handoff_minutes')::numeric = 5
        AND (p_snapshot->>'pickup_minutes')::numeric BETWEEN 1 AND 60
        AND (p_snapshot->>'pickup_minutes')::numeric = trunc((p_snapshot->>'pickup_minutes')::numeric)
      THEN 5 + (p_snapshot->>'pickup_minutes')::numeric
      WHEN p_snapshot->>'pickup_duration_source' = 'warehouse_pickup_regression_v1'
        AND private.warehouse_pickup_key(v_order.pickup_lat, v_order.pickup_lng, v_order.business_owner_id) IS NOT NULL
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
  v_snapshot := private.apply_fixed_eta_departure(
    p_snapshot,
    (v_order.delivery_eta->>'departed_at')::timestamptz
  );
  UPDATE public.orders
  SET delivery_eta = v_snapshot,
      estimated_delivery_at = (v_snapshot->>'initial_predicted_at')::timestamptz
        + make_interval(mins => least(15, greatest(5,
            ceil((v_snapshot->>'initial_total_minutes')::numeric * 0.30)))::integer)
  WHERE id = p_order_id;
  INSERT INTO public.order_status_logs(order_id, status, title, description, logged_by)
  VALUES (
    p_order_id,
    v_order.status,
    'Đã xác lập hạn giao',
    'Hạn giao bằng ETA ban đầu cộng 30% thời lượng dự kiến, làm tròn lên trong khoảng 5 đến 15 phút.',
    p_driver_id
  );
  RETURN v_snapshot;
END;
$function$;
