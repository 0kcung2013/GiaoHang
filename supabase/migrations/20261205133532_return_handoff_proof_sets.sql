-- Preserve the legacy one-photo return command for existing app versions.
-- New clients save 1..5 photos, signature and the existing settlement atomically.
ALTER TABLE public.order_delivery_proofs DROP CONSTRAINT order_delivery_proofs_stage_check,
  ADD CONSTRAINT order_delivery_proofs_stage_check CHECK (stage IN (
    'pickup','pickup_2','pickup_3','pickup_4','pickup_5',
    'delivery','delivery_2','delivery_3','delivery_4','delivery_5',
    'return','return_2','return_3','return_4','return_5','return_signature'
  ));

CREATE FUNCTION private.confirm_order_return_with_proofs(
  p_order_id uuid, p_receiver_name text, p_photos jsonb,
  p_signature_path text, p_note text DEFAULT NULL
) RETURNS public.order_returns
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  delivery public.orders%ROWTYPE;
  mission public.order_returns%ROWTYPE;
  current_photo jsonb;
  lat double precision;
  lng double precision;
  prefix text := 'r2://media/orders/' || p_order_id || '/delivery-proofs/return/photos/';
  signature_prefix text := 'r2://media/orders/' || p_order_id || '/delivery-proofs/return_signature/photos/';
  stages constant text[] := ARRAY['return','return_2','return_3','return_4','return_5'];
  paths text[];
BEGIN
  IF actor IS NULL OR NOT private.account_enabled(actor) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED' USING ERRCODE = '42501';
  END IF;
  IF char_length(trim(COALESCE(p_receiver_name,''))) NOT BETWEEN 2 AND 80 THEN
    RAISE EXCEPTION 'RETURN_RECEIVER_REQUIRED';
  END IF;
  IF jsonb_typeof(p_photos) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'INVALID_RETURN_PROOFS';
  END IF;
  IF jsonb_array_length(p_photos) NOT BETWEEN 1 AND 5
    OR p_signature_path IS NULL
    OR NOT starts_with(p_signature_path, signature_prefix)
    OR substr(p_signature_path, length(signature_prefix)+1) !~ '^[0-9]+_[0-9a-f-]{36}\.png$' THEN
    RAISE EXCEPTION 'INVALID_RETURN_PROOFS';
  END IF;
  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements(p_photos) photo
    WHERE photo->>'storage_path' IS NULL
      OR NOT starts_with(photo->>'storage_path',prefix)
      OR substr(photo->>'storage_path',length(prefix)+1) !~ '^[0-9]+_[0-9a-f-]{36}\.(jpg|png|webp)$'
      OR photo->>'captured_at' IS NULL
      OR photo->>'captured_lat' IS NULL OR photo->>'captured_lng' IS NULL
  ) OR (SELECT count(DISTINCT photo->>'storage_path') FROM jsonb_array_elements(p_photos) photo) <> jsonb_array_length(p_photos) THEN
    RAISE EXCEPTION 'INVALID_RETURN_PROOFS';
  END IF;

  SELECT * INTO delivery FROM public.orders WHERE id=p_order_id FOR UPDATE;
  SELECT * INTO mission FROM public.order_returns WHERE order_id=p_order_id FOR UPDATE;
  IF delivery.driver_id IS DISTINCT FROM actor OR mission.driver_id IS DISTINCT FROM actor THEN
    RAISE EXCEPTION 'DRIVER_NOT_ASSIGNED' USING ERRCODE='42501';
  END IF;
  SELECT array_agg(photo->>'storage_path' ORDER BY ordinality) INTO paths
    FROM jsonb_array_elements(p_photos) WITH ORDINALITY photos(photo,ordinality);
  IF delivery.status='returned' AND mission.status='returned' THEN
    IF paths=(SELECT array_agg(storage_path ORDER BY array_position(stages,stage))
        FROM public.order_delivery_proofs WHERE order_id=p_order_id AND driver_id=actor AND stage=ANY(stages))
      AND p_signature_path=(SELECT storage_path FROM public.order_delivery_proofs WHERE order_id=p_order_id AND driver_id=actor AND stage='return_signature')
      AND trim(p_receiver_name)=mission.receiver_name THEN
      RETURN mission;
    END IF;
    RAISE EXCEPTION 'INVALID_RETURN_COMPLETE_STATE';
  END IF;
  IF delivery.status<>'returning' OR mission.status<>'returning' THEN
    RAISE EXCEPTION 'INVALID_RETURN_COMPLETE_STATE';
  END IF;
  IF EXISTS (SELECT 1 FROM public.order_delivery_proofs WHERE order_id=p_order_id
      AND (stage=ANY(stages) OR stage='return_signature') AND driver_id<>actor) THEN
    RAISE EXCEPTION 'DRIVER_NOT_ASSIGNED';
  END IF;
  FOR current_photo IN SELECT * FROM jsonb_array_elements(p_photos) LOOP
    lat := (current_photo->>'captured_lat')::double precision;
    lng := (current_photo->>'captured_lng')::double precision;
    IF lat NOT BETWEEN -90 AND 90 OR lng NOT BETWEEN -180 AND 180 THEN
      RAISE EXCEPTION 'INVALID_RETURN_PROOFS';
    END IF;
    IF 6371000 * acos(least(1.0,greatest(-1.0,
      cos(radians(mission.destination_lat))*cos(radians(lat))*cos(radians(lng)-radians(mission.destination_lng))
      +sin(radians(mission.destination_lat))*sin(radians(lat))))) > 150 THEN
      RAISE EXCEPTION 'RETURN_OUTSIDE_GEOFENCE';
    END IF;
  END LOOP;
  INSERT INTO public.order_delivery_proofs(order_id,driver_id,stage,storage_path,captured_at,captured_lat,captured_lng)
    SELECT p_order_id,actor,stages[ordinality::integer],photo->>'storage_path',
      (photo->>'captured_at')::timestamptz,(photo->>'captured_lat')::double precision,(photo->>'captured_lng')::double precision
    FROM jsonb_array_elements(p_photos) WITH ORDINALITY photos(photo,ordinality)
    ON CONFLICT ON CONSTRAINT order_delivery_proofs_order_stage_key DO UPDATE SET
      storage_path=EXCLUDED.storage_path,captured_at=EXCLUDED.captured_at,
      captured_lat=EXCLUDED.captured_lat,captured_lng=EXCLUDED.captured_lng;
  INSERT INTO public.order_delivery_proofs(order_id,driver_id,stage,storage_path,captured_at,captured_lat,captured_lng)
    VALUES(p_order_id,actor,'return_signature',p_signature_path,clock_timestamp(),
      (p_photos->0->>'captured_lat')::double precision,(p_photos->0->>'captured_lng')::double precision)
    ON CONFLICT ON CONSTRAINT order_delivery_proofs_order_stage_key DO UPDATE SET
      storage_path=EXCLUDED.storage_path,captured_at=EXCLUDED.captured_at,
      captured_lat=EXCLUDED.captured_lat,captured_lng=EXCLUDED.captured_lng;
  -- Existing command owns fees, advance refunds, driver release and event audit.
  RETURN public.confirm_order_return(p_order_id,p_receiver_name,p_note);
END;
$$;

CREATE FUNCTION public.confirm_order_return_with_proofs(
  p_order_id uuid,p_receiver_name text,p_photos jsonb,p_signature_path text,p_note text DEFAULT NULL
) RETURNS public.order_returns LANGUAGE sql SECURITY INVOKER SET search_path='' AS $$
  SELECT private.confirm_order_return_with_proofs(p_order_id,p_receiver_name,p_photos,p_signature_path,p_note);
$$;
REVOKE ALL ON FUNCTION private.confirm_order_return_with_proofs(uuid,text,jsonb,text,text),
  public.confirm_order_return_with_proofs(uuid,text,jsonb,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION private.confirm_order_return_with_proofs(uuid,text,jsonb,text,text),
  public.confirm_order_return_with_proofs(uuid,text,jsonb,text,text) TO authenticated;
