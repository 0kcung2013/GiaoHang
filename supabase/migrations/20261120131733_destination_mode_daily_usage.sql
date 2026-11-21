-- Destination mode keeps the existing road filters and priority. Quotas belong
-- to the driver profile; a daily counter does not need an independent table.
ALTER TABLE public.drivers
  ADD COLUMN destination_usage_date date,
  ADD COLUMN destination_usage_count smallint NOT NULL DEFAULT 0,
  ADD CONSTRAINT drivers_destination_usage_valid CHECK (
    destination_usage_count BETWEEN 0 AND 2
    AND (destination_usage_date IS NOT NULL OR destination_usage_count=0)
  );
REVOKE INSERT(destination_usage_date,destination_usage_count),
  UPDATE(destination_usage_date,destination_usage_count) ON public.drivers FROM anon,authenticated;

-- Count an existing live session on the day it started. There is no reliable
-- historical activation ledger before rollout; do not invent earlier uses.
UPDATE public.drivers SET
  destination_usage_date=((destination_expires_at-interval '8 hours') AT TIME ZONE 'Asia/Ho_Chi_Minh')::date,
  destination_usage_count=1
WHERE dispatch_mode='destination' AND destination_expires_at>clock_timestamp();

CREATE OR REPLACE FUNCTION private.guard_driver_dispatch_preferences()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
BEGIN
  IF current_user IN ('anon','authenticated') AND
    ((TG_OP='INSERT' AND (NEW.dispatch_mode<>'nearby'
       OR NEW.destination_usage_date IS NOT NULL OR NEW.destination_usage_count<>0)) OR
     (TG_OP='UPDATE' AND ROW(NEW.dispatch_mode,NEW.operating_area_id,NEW.destination_lat,
        NEW.destination_lng,NEW.destination_label,NEW.destination_expires_at,
        NEW.destination_usage_date,NEW.destination_usage_count)
       IS DISTINCT FROM ROW(OLD.dispatch_mode,OLD.operating_area_id,OLD.destination_lat,
        OLD.destination_lng,OLD.destination_label,OLD.destination_expires_at,
        OLD.destination_usage_date,OLD.destination_usage_count))) THEN
    RAISE EXCEPTION 'DISPATCH_PREFERENCES_RPC_REQUIRED';
  END IF;
  RETURN NEW;
END; $$;

-- Explicit server time also makes Vietnam's midnight boundary testable without
-- allowing clients to supply a date or reset their own quota.
CREATE FUNCTION private.driver_destination_usage(p_driver public.drivers,p_now timestamptz)
RETURNS jsonb LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT jsonb_build_object(
    'used_today',CASE WHEN p_driver.destination_usage_date=(p_now AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
      THEN p_driver.destination_usage_count ELSE 0 END,
    'daily_limit',2,
    'server_now',p_now,
    'resets_at',(((p_now AT TIME ZONE 'Asia/Ho_Chi_Minh')::date+1)::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh')
  );
$$;
REVOKE ALL ON FUNCTION private.driver_destination_usage(public.drivers,timestamptz) FROM PUBLIC,anon,authenticated;

CREATE FUNCTION public.get_driver_destination_usage()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_driver public.drivers;
BEGIN
  SELECT * INTO v_driver FROM public.drivers WHERE user_id=auth.uid() AND approval_status='approved';
  IF NOT FOUND THEN RAISE EXCEPTION 'DRIVER_REQUIRED'; END IF;
  RETURN private.driver_destination_usage(v_driver,clock_timestamp());
END; $$;
REVOKE ALL ON FUNCTION public.get_driver_destination_usage() FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.get_driver_destination_usage() TO authenticated;

-- Both old and current app RPC signatures pass through this implementation.
CREATE OR REPLACE FUNCTION public.set_driver_dispatch_preferences(
  p_mode text,p_area_id text DEFAULT NULL,p_destination_lat double precision DEFAULT NULL,
  p_destination_lng double precision DEFAULT NULL,p_destination_label text DEFAULT NULL
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE
  v_user uuid := auth.uid(); v_driver public.drivers;
  v_now timestamptz; v_today date; v_used integer; v_new_session boolean := false;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'DRIVER_REQUIRED'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('driver-assignment:'||v_user::text,0));
  SELECT * INTO v_driver FROM public.drivers
    WHERE user_id=v_user AND approval_status='approved' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'DRIVER_REQUIRED'; END IF;
  v_now := clock_timestamp();
  IF EXISTS(SELECT 1 FROM public.orders WHERE offered_driver_id=v_user AND driver_id IS NULL
    AND status IN ('pending','confirmed') AND offer_expires_at>v_now AND assignment_timed_out_at IS NULL) THEN
    RAISE EXCEPTION 'DISPATCH_OFFER_PENDING';
  END IF;
  IF p_mode NOT IN ('nearby','area','destination') OR p_mode IS NULL THEN RAISE EXCEPTION 'INVALID_DISPATCH_MODE'; END IF;
  IF p_mode='area' AND NOT EXISTS(SELECT 1 FROM public.driver_operating_areas WHERE id=p_area_id AND enabled) THEN
    RAISE EXCEPTION 'OPERATING_AREA_UNAVAILABLE';
  END IF;
  IF p_mode='destination' AND (p_destination_lat IS NULL OR p_destination_lng IS NULL
    OR NOT (p_destination_lat BETWEEN -90 AND 90 AND p_destination_lng BETWEEN -180 AND 180)
    OR nullif(btrim(p_destination_label),'') IS NULL OR length(p_destination_label)>300) THEN
    RAISE EXCEPTION 'INVALID_DESTINATION';
  END IF;
  IF p_mode='destination' THEN
    -- Re-saving the same live destination is idempotent, including across
    -- devices/restarts. It cannot extend the eight-hour session indefinitely.
    v_new_session := NOT coalesce(v_driver.dispatch_mode='destination'
      AND v_driver.destination_expires_at>v_now
      AND abs(v_driver.destination_lat-p_destination_lat)<=1e-9
      AND abs(v_driver.destination_lng-p_destination_lng)<=1e-9,false);
    IF v_new_session THEN
      v_today := (v_now AT TIME ZONE 'Asia/Ho_Chi_Minh')::date;
      v_used := (private.driver_destination_usage(v_driver,v_now)->>'used_today')::integer;
      IF v_used>=2 THEN RAISE EXCEPTION 'DESTINATION_DAILY_LIMIT_REACHED'; END IF;
    END IF;
  END IF;
  UPDATE public.drivers SET dispatch_mode=p_mode,
    operating_area_id=CASE WHEN p_mode='area' THEN p_area_id END,
    destination_lat=CASE WHEN p_mode='destination' THEN p_destination_lat END,
    destination_lng=CASE WHEN p_mode='destination' THEN p_destination_lng END,
    destination_label=CASE WHEN p_mode='destination' THEN btrim(p_destination_label) END,
    destination_expires_at=CASE WHEN p_mode='destination' THEN
      CASE WHEN v_new_session THEN v_now+interval '8 hours' ELSE v_driver.destination_expires_at END END,
    destination_usage_date=CASE WHEN v_new_session THEN v_today ELSE destination_usage_date END,
    destination_usage_count=CASE WHEN v_new_session THEN v_used+1 ELSE destination_usage_count END
  WHERE user_id=v_user;
END; $$;
