-- Remove departure preparation time (Chuẩn bị xuất phát) from new assignment ETA snapshots.
-- New snapshots have preparation_minutes = 0, so departure only records departed_at
-- without subtracting 5 minutes or re-injecting preparation_minutes = 5.
-- Pre-rollout snapshots that still include preparation_minutes > 0 retain their
-- one-time early-departure adjustment idempotently.

COMMENT ON COLUMN public.orders.delivery_eta IS
  'ETA computed once per assignment without departure preparation time (travel + pickup + handoff). Historical LightGBM, no GPS history; independent of delivery deadline.';

CREATE OR REPLACE FUNCTION private.apply_fixed_eta_departure(p_snapshot jsonb, p_departed_at timestamptz)
RETURNS jsonb LANGUAGE plpgsql IMMUTABLE SET search_path = '' AS $$
DECLARE
  v_prep numeric := 0;
  v_saved numeric := 0;
  v_assigned timestamptz;
  v_initial_total numeric;
BEGIN
  IF p_snapshot IS NULL OR p_departed_at IS NULL THEN
    RETURN p_snapshot;
  END IF;
  IF p_snapshot->>'calculation_mode' IS DISTINCT FROM 'assignment_once_v1'
    OR p_snapshot->>'initial_predicted_at' IS NULL THEN
    RETURN p_snapshot || jsonb_build_object('departed_at', p_departed_at);
  END IF;
  v_prep := GREATEST(0,
    COALESCE((p_snapshot->>'preparation_minutes')::numeric, 0) +
    COALESCE((p_snapshot->>'preparation_removed_minutes')::numeric, 0));
  IF v_prep = 0 THEN
    RETURN p_snapshot || jsonb_build_object(
      'departed_at', p_departed_at,
      'preparation_removed_minutes', 0,
      'preparation_minutes', 0);
  END IF;
  v_assigned := (p_snapshot->>'assigned_at')::timestamptz;
  IF p_departed_at >= v_assigned
    AND p_departed_at < v_assigned + v_prep * interval '1 minute' THEN
    v_saved := v_prep;
  END IF;
  v_initial_total := COALESCE(
    (p_snapshot->>'initial_total_minutes')::numeric,
    (p_snapshot->>'initial_remaining_minutes')::numeric
  );
  RETURN p_snapshot || jsonb_build_object(
    'departed_at', p_departed_at,
    'preparation_removed_minutes', v_saved,
    'preparation_minutes', v_prep - v_saved,
    'remaining_minutes', v_initial_total - v_saved,
    'predicted_at', (p_snapshot->>'initial_predicted_at')::timestamptz - v_saved * interval '1 minute');
END;
$$;

REVOKE ALL ON FUNCTION private.apply_fixed_eta_departure(jsonb, timestamptz) FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA private TO service_role;
GRANT EXECUTE ON FUNCTION private.apply_fixed_eta_departure(jsonb, timestamptz) TO service_role;
