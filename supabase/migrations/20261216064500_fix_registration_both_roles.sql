-- Fix driver and customer registration flows:
-- 1. Allow create_driver_profile() to update public.users during initial driver
--    onboarding or rejected-KYC re-submission while keeping direct driver
--    UPDATEs on public.users blocked and preventing already-approved drivers
--    from bypassing admin approval via create_driver_profile().
-- 2. Persist phone number from auth.users metadata in handle_new_user() and
--    ensure_user_record() so customer (and driver) registration does not drop
--    the phone number.
-- 3. Restrict self-signup role assignment in handle_new_user() to customer/driver.

CREATE OR REPLACE FUNCTION public.reject_driver_direct_profile_update()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid := (SELECT auth.uid());
  v_actor_role public.user_role;
  v_onboarding_rpc boolean :=
    COALESCE(current_setting('app.driver_onboarding_rpc', true), '') = 'on';
BEGIN
  IF v_actor_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT actor.role
  INTO v_actor_role
  FROM public.users AS actor
  WHERE actor.id = v_actor_id;

  IF OLD.role = 'driver'::public.user_role
    AND v_actor_id = OLD.id
    AND v_actor_role = 'driver'::public.user_role THEN
    IF v_onboarding_rpc
      AND NOT EXISTS (
        SELECT 1
        FROM public.drivers AS d
        WHERE d.user_id = OLD.id
          AND d.approval_status = 'approved'::public.approval_status
      ) THEN
      RETURN NEW;
    END IF;
    RAISE EXCEPTION 'DRIVER_PROFILE_CHANGES_REQUIRE_ADMIN_APPROVAL';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.reject_driver_direct_profile_update()
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.create_driver_profile(
  p_email text,
  p_full_name text,
  p_phone text,
  p_vehicle_type text,
  p_license_plate text,
  p_vehicle_brand_model text DEFAULT NULL,
  p_vehicle_color text DEFAULT NULL,
  p_avatar_url text DEFAULT NULL,
  p_id_card_number text DEFAULT NULL,
  p_id_card_front_url text DEFAULT NULL,
  p_id_card_back_url text DEFAULT NULL,
  p_driver_license_number text DEFAULT NULL,
  p_driver_license_url text DEFAULT NULL,
  p_vehicle_photo_url text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_existing_role public.user_role;
  v_existing_approval public.approval_status;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT u.role
  INTO v_existing_role
  FROM public.users AS u
  WHERE u.id = v_user_id;

  IF v_existing_role IN ('admin'::public.user_role, 'support'::public.user_role) THEN
    RAISE EXCEPTION 'FORBIDDEN_ROLE_CHANGE';
  END IF;

  SELECT d.approval_status
  INTO v_existing_approval
  FROM public.drivers AS d
  WHERE d.user_id = v_user_id;

  IF v_existing_approval = 'approved'::public.approval_status THEN
    RAISE EXCEPTION 'DRIVER_PROFILE_CHANGES_REQUIRE_ADMIN_APPROVAL';
  END IF;

  PERFORM set_config('app.driver_onboarding_rpc', 'on', true);

  INSERT INTO public.users (id, email, full_name, phone, role, avatar_url, created_at)
  VALUES (
    v_user_id,
    p_email,
    p_full_name,
    NULLIF(btrim(p_phone), ''),
    'driver'::public.user_role,
    NULLIF(btrim(p_avatar_url), ''),
    now()
  )
  ON CONFLICT (id) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    phone = COALESCE(EXCLUDED.phone, public.users.phone),
    role = EXCLUDED.role,
    avatar_url = COALESCE(EXCLUDED.avatar_url, public.users.avatar_url);

  PERFORM set_config('app.driver_onboarding_rpc', 'off', true);

  INSERT INTO public.drivers (
    user_id,
    vehicle_type,
    license_plate,
    vehicle_brand_model,
    vehicle_color,
    id_card_number,
    id_card_front_url,
    id_card_back_url,
    driver_license_number,
    driver_license_url,
    vehicle_photo_url,
    is_available,
    approval_status,
    submitted_at,
    rejection_reason,
    updated_at
  )
  VALUES (
    v_user_id,
    p_vehicle_type,
    p_license_plate,
    NULLIF(btrim(p_vehicle_brand_model), ''),
    NULLIF(btrim(p_vehicle_color), ''),
    NULLIF(btrim(p_id_card_number), ''),
    NULLIF(btrim(p_id_card_front_url), ''),
    NULLIF(btrim(p_id_card_back_url), ''),
    NULLIF(btrim(p_driver_license_number), ''),
    NULLIF(btrim(p_driver_license_url), ''),
    NULLIF(btrim(p_vehicle_photo_url), ''),
    false,
    'pending'::public.approval_status,
    now(),
    NULL,
    now()
  )
  ON CONFLICT (user_id) DO UPDATE SET
    vehicle_type = EXCLUDED.vehicle_type,
    license_plate = EXCLUDED.license_plate,
    vehicle_brand_model = COALESCE(EXCLUDED.vehicle_brand_model, public.drivers.vehicle_brand_model),
    vehicle_color = COALESCE(EXCLUDED.vehicle_color, public.drivers.vehicle_color),
    id_card_number = COALESCE(EXCLUDED.id_card_number, public.drivers.id_card_number),
    id_card_front_url = COALESCE(EXCLUDED.id_card_front_url, public.drivers.id_card_front_url),
    id_card_back_url = COALESCE(EXCLUDED.id_card_back_url, public.drivers.id_card_back_url),
    driver_license_number = COALESCE(EXCLUDED.driver_license_number, public.drivers.driver_license_number),
    driver_license_url = COALESCE(EXCLUDED.driver_license_url, public.drivers.driver_license_url),
    vehicle_photo_url = COALESCE(EXCLUDED.vehicle_photo_url, public.drivers.vehicle_photo_url),
    approval_status = 'pending'::public.approval_status,
    rejection_reason = NULL,
    submitted_at = now(),
    updated_at = now();
END;
$function$;

REVOKE ALL ON FUNCTION public.create_driver_profile(
  text, text, text, text, text, text, text, text, text, text, text, text, text, text
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_driver_profile(
  text, text, text, text, text, text, text, text, text, text, text, text, text, text
) TO authenticated;

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_role public.user_role := CASE
    WHEN NEW.raw_user_meta_data ->> 'role' = 'driver' THEN 'driver'::public.user_role
    ELSE 'customer'::public.user_role
  END;
  v_full_name text := COALESCE(
    NULLIF(btrim(NEW.raw_user_meta_data ->> 'full_name'), ''),
    NULLIF(btrim(NEW.raw_user_meta_data ->> 'name'), ''),
    ''
  );
  v_phone text := NULLIF(btrim(NEW.raw_user_meta_data ->> 'phone'), '');
BEGIN
  INSERT INTO public.users (id, email, full_name, phone, role, created_at)
  VALUES (
    NEW.id,
    NEW.email,
    v_full_name,
    v_phone,
    v_role,
    NOW()
  )
  ON CONFLICT (id) DO UPDATE SET
    full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.users.full_name),
    phone = COALESCE(EXCLUDED.phone, public.users.phone);
  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RAISE LOG 'handle_new_user error: %', SQLERRM;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.ensure_user_record()
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_email text;
  v_full_name text;
  v_phone text;
  v_role text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT email, full_name, role::text
    INTO v_email, v_full_name, v_role
  FROM public.users
  WHERE id = v_user_id;

  IF v_role IS NOT NULL THEN
    RETURN v_role;
  END IF;

  SELECT
    u.email,
    COALESCE(
      NULLIF(btrim(u.raw_user_meta_data ->> 'full_name'), ''),
      NULLIF(btrim(u.raw_user_meta_data ->> 'name'), ''),
      ''
    ),
    NULLIF(btrim(u.raw_user_meta_data ->> 'phone'), '')
  INTO v_email, v_full_name, v_phone
  FROM auth.users AS u
  WHERE u.id = v_user_id;

  INSERT INTO public.users (id, email, full_name, phone, role, created_at)
  VALUES (v_user_id, v_email, v_full_name, v_phone, 'customer'::public.user_role, now())
  ON CONFLICT (id) DO UPDATE SET
    full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.users.full_name),
    phone = COALESCE(EXCLUDED.phone, public.users.phone);

  RETURN 'customer';
END;
$function$;
