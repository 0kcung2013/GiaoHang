ALTER TABLE public.drivers
  ADD COLUMN online_idle_expires_at timestamptz;

REVOKE INSERT (online_idle_expires_at), UPDATE (online_idle_expires_at)
  ON public.drivers FROM PUBLIC, anon, authenticated;

CREATE INDEX drivers_online_idle_due_idx
  ON public.drivers (online_idle_expires_at, user_id)
  WHERE is_available IS TRUE AND online_idle_expires_at IS NOT NULL;

CREATE FUNCTION private.is_driver_idle_blocking_status(p_status public.order_status)
RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT
SET search_path = ''
AS $$
  SELECT p_status IN ('assigned', 'picking_up', 'delivering', 'risk_hold',
                      'return_approved', 'returning');
$$;

CREATE FUNCTION private.driver_has_unfinished_work(p_driver_user_id uuid)
RETURNS boolean
LANGUAGE sql STABLE STRICT
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.orders AS o
    WHERE o.driver_id = p_driver_user_id
      AND private.is_driver_idle_blocking_status(o.status)
  );
$$;

CREATE FUNCTION private.set_driver_idle_deadline_on_availability()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.is_available IS NOT TRUE THEN
    NEW.online_idle_expires_at := NULL;
  ELSIF TG_OP = 'INSERT' OR OLD.is_available IS NOT TRUE THEN
    NEW.online_idle_expires_at := CASE
      WHEN NOT private.driver_has_unfinished_work(NEW.user_id)
      THEN clock_timestamp() + interval '2 hours'
    END;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER drivers_set_idle_deadline
  BEFORE INSERT OR UPDATE OF is_available ON public.drivers
  FOR EACH ROW EXECUTE FUNCTION private.set_driver_idle_deadline_on_availability();

CREATE FUNCTION private.sync_driver_idle_deadline_after_order()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_previous_driver uuid;
  v_next_driver uuid;
  v_driver_user_id uuid;
BEGIN
  IF TG_OP <> 'INSERT' AND private.is_driver_idle_blocking_status(OLD.status) THEN
    v_previous_driver := OLD.driver_id;
  END IF;
  IF TG_OP <> 'DELETE' AND private.is_driver_idle_blocking_status(NEW.status) THEN
    v_next_driver := NEW.driver_id;
  END IF;
  IF v_previous_driver IS NOT DISTINCT FROM v_next_driver THEN
    RETURN NULL;
  END IF;

  FOR v_driver_user_id IN
    SELECT d.user_id FROM public.drivers AS d
    WHERE d.user_id IN (v_previous_driver, v_next_driver) AND d.is_available IS TRUE
    ORDER BY d.user_id
    FOR NO KEY UPDATE
  LOOP
    UPDATE public.drivers AS d
    SET online_idle_expires_at = CASE
      WHEN NOT private.driver_has_unfinished_work(v_driver_user_id)
      THEN clock_timestamp() + interval '2 hours'
    END
    WHERE d.user_id = v_driver_user_id;
  END LOOP;
  RETURN NULL;
END;
$$;

CREATE TRIGGER orders_sync_driver_idle_deadline
  AFTER INSERT OR DELETE OR UPDATE OF status, driver_id ON public.orders
  FOR EACH ROW EXECUTE FUNCTION private.sync_driver_idle_deadline_after_order();

CREATE FUNCTION private.guard_offer_driver_idle_deadline()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.offered_driver_id IS NULL OR NEW.driver_id IS NOT NULL
     OR (TG_OP = 'UPDATE' AND NEW.offered_driver_id IS NOT DISTINCT FROM OLD.offered_driver_id
         AND (NEW.offer_expires_at IS NULL OR NEW.offer_expires_at <= OLD.offer_expires_at)) THEN
    RETURN NEW;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.drivers AS d
    WHERE d.user_id = NEW.offered_driver_id AND d.is_available IS TRUE
      AND d.online_idle_expires_at <= clock_timestamp()
  ) THEN
    -- The road dispatcher already skips a candidate on unique_violation.
    RAISE unique_violation USING MESSAGE = 'DRIVER_OFFLINE';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER orders_guard_offer_driver_idle_deadline
  BEFORE INSERT OR UPDATE OF offered_driver_id, offer_expires_at ON public.orders
  FOR EACH ROW EXECUTE FUNCTION private.guard_offer_driver_idle_deadline();

CREATE FUNCTION private.expire_driver_online_idle_sessions()
RETURNS integer
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_cutoff timestamptz := clock_timestamp();
  v_driver_user_id uuid;
  v_expired integer := 0;
BEGIN
  FOR v_driver_user_id IN
    SELECT d.user_id FROM public.drivers AS d
    WHERE d.is_available IS TRUE AND d.online_idle_expires_at IS NOT NULL
      AND d.online_idle_expires_at <= v_cutoff
    ORDER BY d.online_idle_expires_at, d.user_id
    LIMIT 200
  LOOP
    -- Match the assignment RPCs' lock order. Skip drivers being processed.
    IF NOT pg_try_advisory_xact_lock(hashtextextended('driver-assignment:' || v_driver_user_id::text, 0)) THEN
      CONTINUE;
    END IF;
    PERFORM 1 FROM public.drivers AS d
    WHERE d.user_id = v_driver_user_id AND d.is_available IS TRUE
      AND d.online_idle_expires_at <= v_cutoff
    FOR NO KEY UPDATE SKIP LOCKED;
    IF NOT FOUND OR private.driver_has_unfinished_work(v_driver_user_id) THEN
      CONTINUE;
    END IF;
    IF EXISTS (
      SELECT 1 FROM public.orders AS o
      WHERE o.offered_driver_id = v_driver_user_id AND o.driver_id IS NULL
        AND o.status IN ('pending', 'confirmed') AND o.assignment_timed_out_at IS NULL
        AND o.offer_expires_at > clock_timestamp()
    ) THEN
      CONTINUE;
    END IF;

    UPDATE public.drivers SET is_available = false, updated_at = clock_timestamp()
    WHERE user_id = v_driver_user_id;
    v_expired := v_expired + 1;
  END LOOP;
  RETURN v_expired;
END;
$$;

REVOKE ALL ON FUNCTION private.is_driver_idle_blocking_status(public.order_status),
  private.driver_has_unfinished_work(uuid), private.set_driver_idle_deadline_on_availability(),
  private.sync_driver_idle_deadline_after_order(), private.guard_offer_driver_idle_deadline(),
  private.expire_driver_online_idle_sessions() FROM PUBLIC, anon, authenticated;

-- Existing Online drivers get a full waiting window starting at rollout.
UPDATE public.drivers AS d SET online_idle_expires_at = statement_timestamp() + interval '2 hours'
WHERE d.is_available IS TRUE AND NOT private.driver_has_unfinished_work(d.user_id);

SELECT cron.schedule('driver-online-idle-timeout', '15 seconds',
  'SELECT private.expire_driver_online_idle_sessions()');
