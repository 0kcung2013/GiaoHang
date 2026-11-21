-- Keep the original proof stages and unique key for existing clients.
ALTER TABLE public.order_delivery_proofs
  DROP CONSTRAINT order_delivery_proofs_stage_check,
  ADD CONSTRAINT order_delivery_proofs_stage_check
    CHECK (stage IN ('pickup', 'pickup_2', 'pickup_3', 'pickup_4', 'pickup_5', 'delivery', 'return'));

-- Supplemental rows can only be revised through the set-writing RPC.
CREATE POLICY order_delivery_proofs_legacy_updates
  ON public.order_delivery_proofs AS RESTRICTIVE FOR UPDATE TO authenticated
  USING (stage IN ('pickup', 'delivery', 'return'))
  WITH CHECK (stage IN ('pickup', 'delivery', 'return'));

CREATE FUNCTION private.save_pickup_proofs(p_order_id uuid, p_photos jsonb)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  pickup_order public.orders%ROWTYPE;
  proof_prefix text := 'r2://media/orders/' || p_order_id || '/delivery-proofs/pickup/photos/';
  pickup_stages text[] := ARRAY['pickup', 'pickup_2', 'pickup_3', 'pickup_4', 'pickup_5'];
BEGIN
  IF actor IS NULL OR NOT private.account_enabled(actor) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO pickup_order FROM public.orders
  WHERE id = p_order_id AND driver_id = actor FOR UPDATE;
  IF NOT FOUND OR pickup_order.status <> 'picking_up' THEN
    RAISE EXCEPTION 'PICKUP_ASSIGNMENT_CHANGED';
  END IF;

  IF jsonb_typeof(p_photos) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_PICKUP_PHOTOS';
  END IF;
  IF jsonb_array_length(p_photos) NOT BETWEEN 1 AND 5 OR EXISTS (
    SELECT 1 FROM jsonb_array_elements(p_photos) AS photo
    WHERE photo->>'storage_path' IS NULL
       OR NOT starts_with(photo->>'storage_path', proof_prefix)
       OR substr(photo->>'storage_path', length(proof_prefix) + 1)
          !~ '^[0-9]+_[0-9a-f-]{36}\.(jpg|png|webp)$'
       OR photo->>'captured_at' IS NULL
       OR photo->>'captured_lat' IS NULL
       OR photo->>'captured_lng' IS NULL
  ) OR (
    SELECT count(DISTINCT photo->>'storage_path')
    FROM jsonb_array_elements(p_photos) AS photo
  ) <> jsonb_array_length(p_photos) THEN
    RAISE EXCEPTION 'INVALID_PICKUP_PHOTOS';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.order_delivery_proofs
    WHERE order_id = p_order_id AND stage = ANY(pickup_stages) AND driver_id <> actor
  ) THEN
    RAISE EXCEPTION 'PICKUP_ASSIGNMENT_CHANGED';
  END IF;

  -- Remove only changed slots so moving a photo cannot collide with its old path.
  DELETE FROM public.order_delivery_proofs AS proof
  WHERE proof.order_id = p_order_id AND proof.stage = ANY(pickup_stages)
    AND proof.storage_path IS DISTINCT FROM
      (p_photos -> (array_position(pickup_stages, proof.stage) - 1) ->> 'storage_path');

  INSERT INTO public.order_delivery_proofs (
    order_id, driver_id, stage, storage_path, captured_at, captured_lat, captured_lng
  )
  SELECT p_order_id, actor, pickup_stages[ordinality::integer], photo->>'storage_path',
    (photo->>'captured_at')::timestamptz, (photo->>'captured_lat')::double precision,
    (photo->>'captured_lng')::double precision
  FROM jsonb_array_elements(p_photos) WITH ORDINALITY AS photos(photo, ordinality)
  ON CONFLICT (order_id, stage) DO NOTHING;
END;
$$;

CREATE FUNCTION public.save_pickup_proofs(p_order_id uuid, p_photos jsonb)
RETURNS void
LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.save_pickup_proofs(p_order_id, p_photos);
$$;

REVOKE ALL ON FUNCTION private.save_pickup_proofs(uuid, jsonb),
  public.save_pickup_proofs(uuid, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.save_pickup_proofs(uuid, jsonb),
  public.save_pickup_proofs(uuid, jsonb) TO authenticated;
