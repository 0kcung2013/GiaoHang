-- Allow system announcements to target both customers and drivers atomically
-- using target_role = 'all'. Preserves existing 'customer' and 'driver' rows
-- and idempotent request_id handling.

ALTER TABLE private.system_announcements
  DROP CONSTRAINT IF EXISTS system_announcements_target_role_check;

ALTER TABLE private.system_announcements
  ADD CONSTRAINT system_announcements_target_role_check
  CHECK (target_role = ANY (ARRAY['customer'::text, 'driver'::text, 'all'::text]));

CREATE OR REPLACE FUNCTION private.send_system_announcement(
  p_request_id uuid,
  p_target_role text,
  p_title text,
  p_body text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  actor uuid := private.account_control_staff();
  clean_title text := regexp_replace(coalesce(p_title, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  clean_body text := regexp_replace(coalesce(p_body, ''), '^[[:space:]]+|[[:space:]]+$', '', 'g');
  announcement private.system_announcements%ROWTYPE;
  delivered integer;
BEGIN
  IF p_request_id IS NULL OR p_target_role IS NULL
    OR p_target_role NOT IN ('customer', 'driver', 'all')
    OR char_length(clean_title) NOT BETWEEN 1 AND 120
    OR char_length(clean_body) NOT BETWEEN 1 AND 2000 THEN
    RAISE EXCEPTION 'INVALID_SYSTEM_ANNOUNCEMENT' USING ERRCODE = '22023';
  END IF;

  INSERT INTO private.system_announcements (
    id, sender_id, sender_name, sender_role, target_role, title, body
  )
  SELECT
    p_request_id,
    u.id,
    coalesce(
      nullif(btrim(u.full_name), ''),
      CASE WHEN u.role = 'admin' THEN 'Quản trị viên' ELSE 'CSKH' END
    ),
    u.role::text,
    p_target_role,
    clean_title,
    clean_body
  FROM public.users u
  WHERE u.id = actor AND u.role IN ('admin', 'support')
  ON CONFLICT (id) DO NOTHING
  RETURNING * INTO announcement;

  IF NOT FOUND THEN
    SELECT * INTO announcement
    FROM private.system_announcements
    WHERE id = p_request_id;
    IF NOT FOUND OR announcement.sender_id IS DISTINCT FROM actor THEN
      RAISE EXCEPTION 'STAFF_REQUIRED' USING ERRCODE = '42501';
    END IF;
    IF (announcement.target_role, announcement.title, announcement.body)
      IS DISTINCT FROM (p_target_role, clean_title, clean_body) THEN
      RAISE EXCEPTION 'SYSTEM_ANNOUNCEMENT_REQUEST_CONFLICT' USING ERRCODE = '22023';
    END IF;
    RETURN to_jsonb(announcement);
  END IF;

  INSERT INTO public.notifications (
    user_id, title, body, type, is_read, created_at, system_announcement_id
  )
  SELECT
    u.id,
    announcement.title,
    announcement.body,
    'system',
    false,
    announcement.created_at,
    announcement.id
  FROM public.users u
  WHERE (announcement.target_role IN ('customer', 'all') AND u.role = 'customer')
     OR (announcement.target_role IN ('driver', 'all') AND u.role = 'driver');
  GET DIAGNOSTICS delivered = ROW_COUNT;

  IF delivered = 0 THEN
    RAISE EXCEPTION 'SYSTEM_ANNOUNCEMENT_NO_RECIPIENTS' USING ERRCODE = '22023';
  END IF;

  UPDATE private.system_announcements
  SET recipient_count = delivered
  WHERE id = p_request_id
  RETURNING * INTO announcement;

  RETURN to_jsonb(announcement);
END;
$$;
