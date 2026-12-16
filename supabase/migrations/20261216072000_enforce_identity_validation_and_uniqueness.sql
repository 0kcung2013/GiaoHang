-- Enforce strict format & uniqueness constraints for identity/KYC fields
-- across customer registration/edit and driver registration/profile changes.

-- 1. Partial unique indexes on public.drivers (all existing rows verified unique).
CREATE UNIQUE INDEX IF NOT EXISTS drivers_id_card_number_unique_idx
  ON public.drivers (btrim(id_card_number))
  WHERE NULLIF(btrim(id_card_number), '') IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS drivers_driver_license_number_unique_idx
  ON public.drivers (btrim(driver_license_number))
  WHERE NULLIF(btrim(driver_license_number), '') IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS drivers_license_plate_norm_unique_idx
  ON public.drivers (upper(regexp_replace(license_plate, '[^A-Za-z0-9]', '', 'g')))
  WHERE NULLIF(btrim(license_plate), '') IS NOT NULL;

-- 2. Trigger on public.users: enforce 10-digit VN phone format & uniqueness on
--    insert or phone change (preserves any pre-existing legacy rows untouched).
CREATE OR REPLACE FUNCTION private.enforce_user_phone_constraints()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_raw text;
  v_phone text;
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.phone IS NOT DISTINCT FROM OLD.phone THEN
    RETURN NEW;
  END IF;

  v_raw := NULLIF(btrim(COALESCE(NEW.phone, '')), '');
  IF v_raw IS NULL THEN
    NEW.phone := NULL;
    RETURN NEW;
  END IF;

  v_phone := regexp_replace(v_raw, '\D', '', 'g');
  IF v_phone ~ '^84[0-9]{9}$' THEN
    v_phone := '0' || substr(v_phone, 3);
  END IF;

  IF v_phone !~ '^0[0-9]{9}$' THEN
    RAISE EXCEPTION 'INVALID_PHONE_FORMAT';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.users AS u
    WHERE u.id <> NEW.id
      AND regexp_replace(COALESCE(u.phone, ''), '\D', '', 'g') = v_phone
  ) THEN
    RAISE EXCEPTION 'DUPLICATE_PHONE';
  END IF;

  NEW.phone := v_phone;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.enforce_user_phone_constraints()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS users_enforce_phone_constraints ON public.users;
CREATE TRIGGER users_enforce_phone_constraints
BEFORE INSERT OR UPDATE OF phone
ON public.users
FOR EACH ROW
EXECUTE FUNCTION private.enforce_user_phone_constraints();

-- 3. Trigger on public.drivers: enforce format & uniqueness for CCCD, GPLX, license plate.
CREATE OR REPLACE FUNCTION private.enforce_driver_identity_constraints()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_id_card text;
  v_license text;
  v_plate text;
  v_plate_key text;
BEGIN
  IF TG_OP = 'INSERT' OR NEW.id_card_number IS DISTINCT FROM OLD.id_card_number THEN
    v_id_card := NULLIF(btrim(COALESCE(NEW.id_card_number, '')), '');
    IF v_id_card IS NOT NULL THEN
      IF v_id_card !~ '^[0-9]{12}$' THEN
        RAISE EXCEPTION 'INVALID_ID_CARD_NUMBER';
      END IF;
      IF EXISTS (
        SELECT 1
        FROM public.drivers AS d
        WHERE d.id <> NEW.id
          AND btrim(COALESCE(d.id_card_number, '')) = v_id_card
      ) THEN
        RAISE EXCEPTION 'DUPLICATE_ID_CARD';
      END IF;
      NEW.id_card_number := v_id_card;
    ELSE
      NEW.id_card_number := NULL;
    END IF;
  END IF;

  IF TG_OP = 'INSERT' OR NEW.driver_license_number IS DISTINCT FROM OLD.driver_license_number THEN
    v_license := NULLIF(btrim(COALESCE(NEW.driver_license_number, '')), '');
    IF v_license IS NOT NULL THEN
      IF v_license !~ '^[0-9]{9,12}$' THEN
        RAISE EXCEPTION 'INVALID_DRIVER_LICENSE_NUMBER';
      END IF;
      IF EXISTS (
        SELECT 1
        FROM public.drivers AS d
        WHERE d.id <> NEW.id
          AND btrim(COALESCE(d.driver_license_number, '')) = v_license
      ) THEN
        RAISE EXCEPTION 'DUPLICATE_DRIVER_LICENSE';
      END IF;
      NEW.driver_license_number := v_license;
    ELSE
      NEW.driver_license_number := NULL;
    END IF;
  END IF;

  IF TG_OP = 'INSERT' OR NEW.license_plate IS DISTINCT FROM OLD.license_plate THEN
    v_plate := NULLIF(upper(btrim(COALESCE(NEW.license_plate, ''))), '');
    IF v_plate IS NOT NULL THEN
      v_plate_key := upper(regexp_replace(v_plate, '[^A-Za-z0-9]', '', 'g'));
      IF char_length(v_plate_key) < 6 OR char_length(v_plate_key) > 15 THEN
        RAISE EXCEPTION 'INVALID_LICENSE_PLATE';
      END IF;
      IF EXISTS (
        SELECT 1
        FROM public.drivers AS d
        WHERE d.id <> NEW.id
          AND upper(regexp_replace(COALESCE(d.license_plate, ''), '[^A-Za-z0-9]', '', 'g')) = v_plate_key
      ) THEN
        RAISE EXCEPTION 'DUPLICATE_LICENSE_PLATE';
      END IF;
      NEW.license_plate := v_plate;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.enforce_driver_identity_constraints()
  FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS drivers_enforce_identity_constraints ON public.drivers;
CREATE TRIGGER drivers_enforce_identity_constraints
BEFORE INSERT OR UPDATE OF id_card_number, driver_license_number, license_plate
ON public.drivers
FOR EACH ROW
EXECUTE FUNCTION private.enforce_driver_identity_constraints();

-- 4. Privacy-safe pre-check RPC for registration & edit forms (returns booleans only).
CREATE OR REPLACE FUNCTION public.check_identity_conflicts(
  p_email text DEFAULT NULL,
  p_phone text DEFAULT NULL,
  p_id_card_number text DEFAULT NULL,
  p_driver_license_number text DEFAULT NULL,
  p_license_plate text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid := (SELECT auth.uid());
  v_email text := NULLIF(lower(btrim(COALESCE(p_email, ''))), '');
  v_phone text := regexp_replace(COALESCE(p_phone, ''), '\D', '', 'g');
  v_id_card text := NULLIF(btrim(COALESCE(p_id_card_number, '')), '');
  v_license text := NULLIF(btrim(COALESCE(p_driver_license_number, '')), '');
  v_plate_key text := NULLIF(upper(regexp_replace(COALESCE(p_license_plate, ''), '[^A-Za-z0-9]', '', 'g')), '');
  v_email_taken boolean := false;
  v_phone_taken boolean := false;
  v_id_card_taken boolean := false;
  v_license_taken boolean := false;
  v_plate_taken boolean := false;
BEGIN
  IF v_phone ~ '^84[0-9]{9}$' THEN
    v_phone := '0' || substr(v_phone, 3);
  END IF;
  v_phone := NULLIF(v_phone, '');

  IF v_email IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.users u
      WHERE lower(u.email) = v_email AND (v_actor_id IS NULL OR u.id <> v_actor_id)
    ) OR EXISTS (
      SELECT 1 FROM auth.users au
      WHERE lower(au.email) = v_email AND (v_actor_id IS NULL OR au.id <> v_actor_id)
    ) INTO v_email_taken;
  END IF;

  IF v_phone IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.users u
      WHERE regexp_replace(COALESCE(u.phone, ''), '\D', '', 'g') = v_phone
        AND (v_actor_id IS NULL OR u.id <> v_actor_id)
    ) INTO v_phone_taken;
  END IF;

  IF v_id_card IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.drivers d
      WHERE btrim(COALESCE(d.id_card_number, '')) = v_id_card
        AND (v_actor_id IS NULL OR d.user_id <> v_actor_id)
    ) INTO v_id_card_taken;
  END IF;

  IF v_license IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.drivers d
      WHERE btrim(COALESCE(d.driver_license_number, '')) = v_license
        AND (v_actor_id IS NULL OR d.user_id <> v_actor_id)
    ) INTO v_license_taken;
  END IF;

  IF v_plate_key IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.drivers d
      WHERE upper(regexp_replace(COALESCE(d.license_plate, ''), '[^A-Za-z0-9]', '', 'g')) = v_plate_key
        AND (v_actor_id IS NULL OR d.user_id <> v_actor_id)
    ) INTO v_plate_taken;
  END IF;

  RETURN jsonb_build_object(
    'email_taken', v_email_taken,
    'phone_taken', v_phone_taken,
    'id_card_taken', v_id_card_taken,
    'driver_license_taken', v_license_taken,
    'license_plate_taken', v_plate_taken
  );
END;
$$;

REVOKE ALL ON FUNCTION public.check_identity_conflicts(text, text, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_identity_conflicts(text, text, text, text, text) TO anon, authenticated;

-- 5. Tighten submit_driver_profile_change_request with format & uniqueness checks.
CREATE OR REPLACE FUNCTION public.submit_driver_profile_change_request(
  p_request_id uuid,
  p_requested_changes jsonb,
  p_reason text
)
RETURNS driver_profile_change_requests
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor_id uuid := (SELECT auth.uid());
  v_request public.driver_profile_change_requests%ROWTYPE;
  v_driver public.drivers%ROWTYPE;
  v_user public.users%ROWTYPE;
  v_allowed_keys constant text[] := ARRAY[
    'full_name', 'email', 'phone', 'avatar_path', 'vehicle_type',
    'vehicle_brand_model', 'vehicle_color', 'license_plate',
    'id_card_number', 'id_card_front_path', 'id_card_back_path',
    'driver_license_number', 'driver_license_path', 'vehicle_photo_path'
  ];
  v_file_keys constant text[] := ARRAY[
    'avatar_path', 'id_card_front_path', 'id_card_back_path',
    'driver_license_path', 'vehicle_photo_path'
  ];
  v_changes jsonb := '{}'::jsonb;
  v_snapshot jsonb := '{}'::jsonb;
  v_key text;
  v_text text;
  v_plate_key text;
  v_current_text text;
  v_snapshot_key text;
  v_changed_count integer := 0;
  v_reason text := NULLIF(btrim(p_reason), '');
  v_required_prefix text;
  v_r2_required_prefix text;
BEGIN
  IF v_actor_id IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_requested_changes IS NULL
    OR jsonb_typeof(p_requested_changes) <> 'object'
    OR p_requested_changes = '{}'::jsonb THEN
    RAISE EXCEPTION 'REQUESTED_CHANGES_REQUIRED';
  END IF;
  IF EXISTS (
    SELECT 1 FROM jsonb_object_keys(p_requested_changes) AS requested_key(key)
    WHERE requested_key.key <> ALL(v_allowed_keys)
  ) THEN
    RAISE EXCEPTION 'UNSUPPORTED_PROFILE_FIELD';
  END IF;
  IF v_reason IS NULL OR char_length(v_reason) < 3 OR char_length(v_reason) > 1000 THEN
    RAISE EXCEPTION 'INVALID_CHANGE_REASON';
  END IF;

  SELECT request.* INTO v_request
  FROM public.driver_profile_change_requests AS request
  WHERE request.id = p_request_id
  FOR UPDATE;
  IF NOT FOUND OR v_request.requested_by <> v_actor_id THEN
    RAISE EXCEPTION 'PROFILE_CHANGE_REQUEST_NOT_FOUND';
  END IF;
  IF v_request.status <> 'draft' THEN
    RAISE EXCEPTION 'PROFILE_CHANGE_REQUEST_NOT_DRAFT';
  END IF;

  SELECT driver.* INTO v_driver
  FROM public.drivers AS driver
  WHERE driver.id = v_request.driver_id AND driver.user_id = v_actor_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'DRIVER_PROFILE_NOT_FOUND'; END IF;

  SELECT app_user.* INTO v_user
  FROM public.users AS app_user
  WHERE app_user.id = v_actor_id
    AND app_user.role = 'driver'::public.user_role
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'DRIVER_ROLE_REQUIRED'; END IF;

  v_required_prefix := v_actor_id::text || '/' || p_request_id::text || '/';
  v_r2_required_prefix := 'r2://media/users/' || v_actor_id::text
    || '/driver-profile-changes/' || p_request_id::text || '/';

  FOREACH v_key IN ARRAY v_allowed_keys LOOP
    CONTINUE WHEN NOT (p_requested_changes ? v_key);
    IF jsonb_typeof(p_requested_changes -> v_key) <> 'string' THEN
      RAISE EXCEPTION 'PROFILE_FIELD_MUST_BE_TEXT: %', v_key;
    END IF;
    v_text := btrim(p_requested_changes ->> v_key);
    IF v_text = '' THEN RAISE EXCEPTION 'PROFILE_FIELD_REQUIRED: %', v_key; END IF;

    CASE v_key
      WHEN 'full_name' THEN
        IF char_length(v_text) < 2 OR char_length(v_text) > 100 THEN RAISE EXCEPTION 'INVALID_FULL_NAME'; END IF;
        v_current_text := v_user.full_name;
      WHEN 'email' THEN
        v_text := lower(v_text);
        IF char_length(v_text) > 254 OR v_text !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$' THEN
          RAISE EXCEPTION 'INVALID_EMAIL';
        END IF;
        IF EXISTS (
          SELECT 1 FROM public.users u WHERE lower(u.email) = v_text AND u.id <> v_actor_id
        ) OR EXISTS (
          SELECT 1 FROM auth.users au WHERE lower(au.email) = v_text AND au.id <> v_actor_id
        ) THEN
          RAISE EXCEPTION 'DUPLICATE_EMAIL';
        END IF;
        v_current_text := lower(v_user.email);
      WHEN 'phone' THEN
        IF v_text !~ '^0[0-9]{9}$' THEN RAISE EXCEPTION 'INVALID_PHONE'; END IF;
        IF EXISTS (
          SELECT 1 FROM public.users u
          WHERE regexp_replace(COALESCE(u.phone, ''), '\D', '', 'g') = v_text
            AND u.id <> v_actor_id
        ) THEN
          RAISE EXCEPTION 'DUPLICATE_PHONE';
        END IF;
        v_current_text := v_user.phone;
      WHEN 'avatar_path' THEN v_current_text := v_user.avatar_url;
      WHEN 'vehicle_type' THEN
        IF char_length(v_text) > 50 THEN RAISE EXCEPTION 'INVALID_VEHICLE_TYPE'; END IF;
        v_current_text := v_driver.vehicle_type;
      WHEN 'vehicle_brand_model' THEN
        IF char_length(v_text) > 120 THEN RAISE EXCEPTION 'INVALID_VEHICLE_MODEL'; END IF;
        v_current_text := v_driver.vehicle_brand_model;
      WHEN 'vehicle_color' THEN
        IF char_length(v_text) > 80 THEN RAISE EXCEPTION 'INVALID_VEHICLE_COLOR'; END IF;
        v_current_text := v_driver.vehicle_color;
      WHEN 'license_plate' THEN
        v_text := upper(v_text);
        v_plate_key := upper(regexp_replace(v_text, '[^A-Za-z0-9]', '', 'g'));
        IF char_length(v_plate_key) < 6 OR char_length(v_plate_key) > 15 THEN
          RAISE EXCEPTION 'INVALID_LICENSE_PLATE';
        END IF;
        IF EXISTS (
          SELECT 1 FROM public.drivers d
          WHERE upper(regexp_replace(COALESCE(d.license_plate, ''), '[^A-Za-z0-9]', '', 'g')) = v_plate_key
            AND d.user_id <> v_actor_id
        ) THEN
          RAISE EXCEPTION 'DUPLICATE_LICENSE_PLATE';
        END IF;
        v_current_text := upper(v_driver.license_plate);
      WHEN 'id_card_number' THEN
        IF v_text !~ '^[0-9]{12}$' THEN RAISE EXCEPTION 'INVALID_ID_CARD_NUMBER'; END IF;
        IF EXISTS (
          SELECT 1 FROM public.drivers d
          WHERE btrim(COALESCE(d.id_card_number, '')) = v_text
            AND d.user_id <> v_actor_id
        ) THEN
          RAISE EXCEPTION 'DUPLICATE_ID_CARD';
        END IF;
        v_current_text := upper(v_driver.id_card_number);
      WHEN 'id_card_front_path' THEN v_current_text := v_driver.id_card_front_url;
      WHEN 'id_card_back_path' THEN v_current_text := v_driver.id_card_back_url;
      WHEN 'driver_license_number' THEN
        IF v_text !~ '^[0-9]{9,12}$' THEN RAISE EXCEPTION 'INVALID_DRIVER_LICENSE_NUMBER'; END IF;
        IF EXISTS (
          SELECT 1 FROM public.drivers d
          WHERE btrim(COALESCE(d.driver_license_number, '')) = v_text
            AND d.user_id <> v_actor_id
        ) THEN
          RAISE EXCEPTION 'DUPLICATE_DRIVER_LICENSE';
        END IF;
        v_current_text := upper(v_driver.driver_license_number);
      WHEN 'driver_license_path' THEN v_current_text := v_driver.driver_license_url;
      WHEN 'vehicle_photo_path' THEN v_current_text := v_driver.vehicle_photo_url;
      ELSE RAISE EXCEPTION 'UNSUPPORTED_PROFILE_FIELD';
    END CASE;

    IF v_key = ANY(v_file_keys) THEN
      IF (
          left(v_text, char_length(v_required_prefix)) <> v_required_prefix
          AND left(v_text, char_length(v_r2_required_prefix)) <> v_r2_required_prefix
        ) OR v_text LIKE '%..%' OR v_text LIKE '%\%' THEN
        RAISE EXCEPTION 'INVALID_PRIVATE_UPLOAD_PATH: %', v_key;
      END IF;
    END IF;

    v_changes := v_changes || jsonb_build_object(v_key, v_text);
    v_snapshot_key := CASE v_key
      WHEN 'avatar_path' THEN 'avatar_url'
      WHEN 'id_card_front_path' THEN 'id_card_front_url'
      WHEN 'id_card_back_path' THEN 'id_card_back_url'
      WHEN 'driver_license_path' THEN 'driver_license_url'
      WHEN 'vehicle_photo_path' THEN 'vehicle_photo_url'
      ELSE v_key
    END;
    v_snapshot := v_snapshot || jsonb_build_object(v_snapshot_key, v_current_text);
    IF v_text IS DISTINCT FROM v_current_text THEN v_changed_count := v_changed_count + 1; END IF;
  END LOOP;

  IF v_changed_count = 0 THEN RAISE EXCEPTION 'NO_PROFILE_CHANGES'; END IF;
  UPDATE public.driver_profile_change_requests
  SET current_snapshot = v_snapshot,
      requested_changes = v_changes,
      reason = v_reason,
      status = 'pending',
      decided_by = NULL,
      decided_at = NULL,
      decision_reason = NULL,
      updated_at = now()
  WHERE id = p_request_id
  RETURNING * INTO v_request;
  RETURN v_request;
END;
$function$;
