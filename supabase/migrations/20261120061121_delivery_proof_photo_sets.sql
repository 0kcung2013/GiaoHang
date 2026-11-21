-- Keep the primary 'delivery' stage and the write policy for older clients.
ALTER TABLE public.order_delivery_proofs
  DROP CONSTRAINT order_delivery_proofs_stage_check,
  ADD CONSTRAINT order_delivery_proofs_stage_check CHECK (stage IN (
    'pickup', 'pickup_2', 'pickup_3', 'pickup_4', 'pickup_5',
    'delivery', 'delivery_2', 'delivery_3', 'delivery_4', 'delivery_5', 'return'
  ));

CREATE FUNCTION private.complete_delivery_with_proofs(p_order_id uuid, p_photos jsonb)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  delivery_status public.order_status;
  proof_prefix text := 'r2://media/orders/' || p_order_id || '/delivery-proofs/delivery/photos/';
  delivery_stages constant text[] := ARRAY['delivery', 'delivery_2', 'delivery_3', 'delivery_4', 'delivery_5'];
  photo_paths text[];
BEGIN
  IF actor IS NULL OR NOT private.account_enabled(actor) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED' USING ERRCODE = '42501';
  END IF;

  IF jsonb_typeof(p_photos) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_DELIVERY_PHOTOS';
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
    RAISE EXCEPTION 'INVALID_DELIVERY_PHOTOS';
  END IF;

  SELECT status INTO delivery_status FROM public.orders
  WHERE id = p_order_id AND driver_id = actor FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'DRIVER_NOT_ASSIGNED';
  END IF;

  IF delivery_status = 'delivered' THEN
    SELECT array_agg(photo->>'storage_path' ORDER BY ordinality) INTO photo_paths
    FROM jsonb_array_elements(p_photos) WITH ORDINALITY AS photos(photo, ordinality);
    IF photo_paths = (
      SELECT array_agg(storage_path ORDER BY array_position(delivery_stages, stage))
      FROM public.order_delivery_proofs
      WHERE order_id = p_order_id AND driver_id = actor AND stage = ANY(delivery_stages)
    ) THEN
      RETURN;
    END IF;
  END IF;
  IF delivery_status <> 'delivering' THEN
    RAISE EXCEPTION 'INVALID_STATUS_TRANSITION';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.order_delivery_proofs
    WHERE order_id = p_order_id AND stage = ANY(delivery_stages) AND driver_id <> actor
  ) THEN
    RAISE EXCEPTION 'DRIVER_NOT_ASSIGNED';
  END IF;

  INSERT INTO public.order_delivery_proofs (
    order_id, driver_id, stage, storage_path, captured_at, captured_lat, captured_lng
  )
  SELECT p_order_id, actor, delivery_stages[ordinality::integer], photo->>'storage_path',
    (photo->>'captured_at')::timestamptz, (photo->>'captured_lat')::double precision,
    (photo->>'captured_lng')::double precision
  FROM jsonb_array_elements(p_photos) WITH ORDINALITY AS photos(photo, ordinality)
  ON CONFLICT ON CONSTRAINT order_delivery_proofs_order_stage_key DO UPDATE SET
    storage_path = EXCLUDED.storage_path,
    captured_at = EXCLUDED.captured_at,
    captured_lat = EXCLUDED.captured_lat,
    captured_lng = EXCLUDED.captured_lng;

  -- The existing transition remains responsible for status, settlement and audit.
  PERFORM 1 FROM public.advance_driver_order_status(p_order_id)
  WHERE new_status = 'delivered';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'INVALID_STATUS_TRANSITION';
  END IF;
END;
$$;

CREATE FUNCTION public.complete_delivery_with_proofs(p_order_id uuid, p_photos jsonb)
RETURNS void
LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.complete_delivery_with_proofs(p_order_id, p_photos);
$$;

REVOKE ALL ON FUNCTION private.complete_delivery_with_proofs(uuid, jsonb),
  public.complete_delivery_with_proofs(uuid, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.complete_delivery_with_proofs(uuid, jsonb),
  public.complete_delivery_with_proofs(uuid, jsonb) TO authenticated;
