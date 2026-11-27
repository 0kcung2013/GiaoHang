CREATE TABLE private.system_announcements (
  sequence bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id uuid NOT NULL UNIQUE,
  sender_id uuid NOT NULL,
  sender_name text NOT NULL,
  sender_role text NOT NULL CHECK (sender_role IN ('admin', 'support')),
  target_role text NOT NULL CHECK (target_role IN ('customer', 'driver')),
  title text NOT NULL CHECK (char_length(title) BETWEEN 1 AND 120),
  body text NOT NULL CHECK (char_length(body) BETWEEN 1 AND 2000),
  recipient_count integer NOT NULL DEFAULT 0 CHECK (recipient_count >= 0),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);

ALTER TABLE private.system_announcements ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE private.system_announcements FROM PUBLIC, anon, authenticated;

ALTER TABLE public.notifications
  ADD COLUMN system_announcement_id uuid REFERENCES private.system_announcements(id),
  ADD CONSTRAINT notifications_system_announcement_check CHECK (
    system_announcement_id IS NULL OR (
      type = 'system' AND order_id IS NULL AND support_ticket_id IS NULL
      AND risk_report_id IS NULL AND review_case_id IS NULL
    )
  );

CREATE UNIQUE INDEX notifications_system_announcement_recipient_idx
  ON public.notifications (system_announcement_id, user_id)
  WHERE system_announcement_id IS NOT NULL;

-- Recipients may mark an announcement read through the existing inbox policy.
CREATE FUNCTION private.protect_system_announcement_notification()
RETURNS trigger LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  IF current_user IN ('authenticated', 'anon') THEN
    IF TG_OP = 'INSERT' THEN
      IF NEW.system_announcement_id IS NOT NULL THEN
        RAISE EXCEPTION 'SYSTEM_ANNOUNCEMENT_IMMUTABLE' USING ERRCODE = '42501';
      END IF;
    ELSIF (OLD.system_announcement_id IS NOT NULL OR NEW.system_announcement_id IS NOT NULL)
      AND (to_jsonb(OLD) - 'is_read') IS DISTINCT FROM (to_jsonb(NEW) - 'is_read') THEN
      RAISE EXCEPTION 'SYSTEM_ANNOUNCEMENT_IMMUTABLE' USING ERRCODE = '42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.protect_system_announcement_notification()
  FROM PUBLIC, anon, authenticated;

CREATE TRIGGER protect_system_announcement_notification
  BEFORE INSERT OR UPDATE ON public.notifications
  FOR EACH ROW EXECUTE FUNCTION private.protect_system_announcement_notification();

CREATE FUNCTION private.send_system_announcement(
  p_request_id uuid, p_target_role text, p_title text, p_body text
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := private.account_control_staff();
  clean_title text := regexp_replace(coalesce(p_title, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  clean_body text := regexp_replace(coalesce(p_body, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  announcement private.system_announcements%ROWTYPE;
  delivered integer;
BEGIN
  IF p_request_id IS NULL OR p_target_role IS NULL
    OR p_target_role NOT IN ('customer', 'driver')
    OR char_length(clean_title) NOT BETWEEN 1 AND 120
    OR char_length(clean_body) NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'INVALID_SYSTEM_ANNOUNCEMENT' USING ERRCODE = '22023';
  END IF;

  INSERT INTO private.system_announcements (id, sender_id, sender_name, sender_role, target_role, title, body)
  SELECT p_request_id, u.id, coalesce(nullif(btrim(u.full_name), ''),
    CASE WHEN u.role = 'admin' THEN 'Quản trị viên' ELSE 'CSKH' END),
    u.role::text, p_target_role, clean_title, clean_body
  FROM public.users u
  WHERE u.id = actor AND u.role IN ('admin', 'support')
  ON CONFLICT (id) DO NOTHING
  RETURNING * INTO announcement;

  IF NOT FOUND THEN
    SELECT * INTO announcement FROM private.system_announcements WHERE id = p_request_id;
    IF NOT FOUND OR announcement.sender_id IS DISTINCT FROM actor THEN
      RAISE EXCEPTION 'STAFF_REQUIRED' USING ERRCODE = '42501';
    END IF;
    IF (announcement.target_role, announcement.title, announcement.body)
      IS DISTINCT FROM (p_target_role, clean_title, clean_body) THEN
      RAISE EXCEPTION 'SYSTEM_ANNOUNCEMENT_REQUEST_CONFLICT' USING ERRCODE = '22023';
    END IF;
    RETURN to_jsonb(announcement);
  END IF;

  INSERT INTO public.notifications (user_id, title, body, type, is_read, created_at, system_announcement_id)
  SELECT u.id, announcement.title, announcement.body, 'system', false, announcement.created_at, announcement.id
  FROM public.users u
  WHERE (announcement.target_role = 'customer' AND u.role = 'customer')
     OR (announcement.target_role = 'driver' AND u.role = 'driver');
  GET DIAGNOSTICS delivered = ROW_COUNT;

  IF delivered = 0 THEN
    RAISE EXCEPTION 'SYSTEM_ANNOUNCEMENT_NO_RECIPIENTS' USING ERRCODE = '22023';
  END IF;

  UPDATE private.system_announcements SET recipient_count = delivered
  WHERE id = p_request_id RETURNING * INTO announcement;
  RETURN to_jsonb(announcement);
END;
$$;

CREATE FUNCTION private.list_system_announcements(p_before_sequence bigint)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  PERFORM private.account_control_staff();
  RETURN (
    SELECT coalesce(jsonb_agg(to_jsonb(page) ORDER BY page.sequence DESC), '[]'::jsonb)
    FROM (
      SELECT sequence, title, body, target_role, sender_name, sender_role, recipient_count, created_at
      FROM private.system_announcements
      WHERE p_before_sequence IS NULL OR sequence < p_before_sequence
      ORDER BY sequence DESC
      LIMIT 21
    ) page
  );
END;
$$;

CREATE FUNCTION public.send_system_announcement(
  p_request_id uuid, p_target_role text, p_title text, p_body text
) RETURNS jsonb LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.send_system_announcement(p_request_id, p_target_role, p_title, p_body);
$$;

CREATE FUNCTION public.list_system_announcements(p_before_sequence bigint DEFAULT NULL)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.list_system_announcements(p_before_sequence);
$$;

REVOKE ALL ON FUNCTION private.send_system_announcement(uuid, text, text, text),
  private.list_system_announcements(bigint),
  public.send_system_announcement(uuid, text, text, text), public.list_system_announcements(bigint)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.send_system_announcement(uuid, text, text, text),
  private.list_system_announcements(bigint),
  public.send_system_announcement(uuid, text, text, text), public.list_system_announcements(bigint)
  TO authenticated;
