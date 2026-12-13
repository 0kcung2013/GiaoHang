-- Tự động đóng hồ sơ hỗ trợ đơn thông thường khi đơn hàng kết thúc
-- (delivered / cancelled / returned). Giữ nguyên hồ sơ kháng cáo / khiếu nại /
-- sự cố rủi ro (risk_report_id) hoặc đơn còn nghĩa vụ hoàn/bàn giao hàng.

CREATE OR REPLACE FUNCTION private.is_appeal_support_subject(p_subject text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT lower(coalesce(p_subject, '')) ~
    '(kháng cáo|khiếu nại|chưa nhận|truy thu|bồi hoàn|tranh chấp|khang cao|khieu nai|chua nhan|truy thu|boi hoan|tranh chap)';
$$;

REVOKE ALL ON FUNCTION private.is_appeal_support_subject(text) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION private.validate_support_ticket_write()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  actor_id uuid := (SELECT auth.uid());
  actor_role public.user_role;
  requester_role public.user_role;
  assignee_role public.user_role;
  accepting boolean := false;
  taking_over boolean := false;
BEGIN
  SELECT role INTO actor_role
  FROM public.users
  WHERE id = actor_id;

  IF TG_OP = 'INSERT' AND current_setting('giaohang.monitoring_ticket', true) = NEW.id::text THEN
    IF NEW.created_by IS DISTINCT FROM NEW.requester_id OR NOT EXISTS (
      SELECT 1 FROM public.orders o WHERE o.id=NEW.order_id
        AND NEW.requester_id IN (o.customer_id,o.driver_id)
    ) THEN RAISE EXCEPTION 'MONITORING_CASE_CONTEXT_INVALID' USING ERRCODE='42501'; END IF;
    NEW.assigned_to:=NULL; NEW.status:='open'; NEW.priority:='high';
    NEW.resolution:=NULL; NEW.risk_report_id:=NULL; NEW.first_response_at:=NULL;
    NEW.escalated_at:=NULL; NEW.created_at:=clock_timestamp(); NEW.updated_at:=NEW.created_at;
    NEW.response_due_at:=NEW.created_at+interval '10 minutes';
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE'
    AND current_setting('giaohang.auto_close_monitoring_ticket', true) = NEW.id::text
    AND OLD.status = 'open'
    AND OLD.assigned_to IS NULL
    AND OLD.risk_report_id IS NULL
    AND OLD.subject LIKE 'Giám sát:%'
    AND NEW.status = 'resolved'
    AND NEW.assigned_to IS NULL
    AND NEW.requester_id IS NOT DISTINCT FROM OLD.requester_id
    AND NEW.order_id IS NOT DISTINCT FROM OLD.order_id
    AND NEW.created_by IS NOT DISTINCT FROM OLD.created_by
    AND NEW.resolution IS NOT NULL
    AND char_length(trim(NEW.resolution)) >= 3 THEN
    NEW.resolved_at := COALESCE(OLD.resolved_at, now());
    NEW.updated_at := now();
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE'
    AND current_setting('giaohang.auto_close_order_ticket', true) = NEW.id::text
    AND OLD.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
    AND OLD.risk_report_id IS NULL
    AND NEW.status = 'resolved'
    AND NEW.requester_id IS NOT DISTINCT FROM OLD.requester_id
    AND NEW.order_id IS NOT DISTINCT FROM OLD.order_id
    AND NEW.created_by IS NOT DISTINCT FROM OLD.created_by
    AND NEW.resolution IS NOT NULL
    AND char_length(trim(NEW.resolution)) >= 3 THEN
    NEW.resolved_at := COALESCE(OLD.resolved_at, now());
    NEW.updated_at := now();
    RETURN NEW;
  END IF;

  IF actor_id IS NULL OR actor_role IS NULL THEN
    IF TG_OP = 'UPDATE' AND actor_id IS NULL THEN
      NEW.updated_at := now();
      RETURN NEW;
    END IF;
    RAISE EXCEPTION 'Authenticated user profile is required'
      USING ERRCODE = '42501';
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF actor_role IN (
      'customer'::public.user_role,
      'driver'::public.user_role
    ) THEN
      NEW.requester_id := actor_id;
      NEW.created_by := actor_id;
      NEW.assigned_to := NULL;
      NEW.status := 'open';
      NEW.resolution := NULL;
      NEW.risk_report_id := NULL;
      NEW.first_response_at := NULL;
      NEW.escalated_at := NULL;
    ELSIF actor_role IN (
      'support'::public.user_role,
      'admin'::public.user_role
    ) THEN
      SELECT role INTO requester_role
      FROM public.users
      WHERE id = NEW.requester_id;
      IF requester_role NOT IN (
        'customer'::public.user_role,
        'driver'::public.user_role
      ) THEN
        RAISE EXCEPTION 'Support ticket requester must be Customer or Driver'
          USING ERRCODE = '23514';
      END IF;
      NEW.created_by := actor_id;
      NEW.assigned_to := COALESCE(NEW.assigned_to, actor_id);
      NEW.status := CASE
        WHEN NEW.assigned_to IS NULL THEN 'open'
        ELSE 'in_progress'
      END;
    ELSE
      RAISE EXCEPTION 'Role cannot create support tickets'
        USING ERRCODE = '42501';
    END IF;

    NEW.created_at := now();
    NEW.updated_at := now();
    NEW.response_due_at := COALESCE(
      NEW.response_due_at,
      now() + interval '4 hours'
    );
    RETURN NEW;
  END IF;

  IF actor_role IN (
    'customer'::public.user_role,
    'driver'::public.user_role
  ) THEN
    IF OLD.requester_id = actor_id
      AND (
        NEW.status = OLD.status
        OR (
          OLD.status IN ('waiting_customer','resolved','closed')
          AND NEW.status = 'in_progress'
        )
      )
      AND (
        to_jsonb(NEW) - ARRAY['status', 'updated_at', 'resolved_at']
      ) = (
        to_jsonb(OLD) - ARRAY['status', 'updated_at', 'resolved_at']
      )
      AND NEW.resolved_at IS NOT DISTINCT FROM (CASE
        WHEN OLD.status IN ('resolved','closed') AND NEW.status = 'in_progress'
          THEN NULL::timestamptz
        ELSE OLD.resolved_at
      END) THEN
      IF OLD.status IN ('resolved','closed') AND NEW.status = 'in_progress' THEN
        NEW.resolved_at := NULL;
      END IF;
      NEW.updated_at := now();
      RETURN NEW;
    END IF;

    RAISE EXCEPTION 'Requester can only update activity by replying'
      USING ERRCODE = '42501';
  END IF;

  IF actor_role NOT IN (
    'support'::public.user_role,
    'admin'::public.user_role
  ) THEN
    RAISE EXCEPTION 'Only Support or Admin can update support tickets'
      USING ERRCODE = '42501';
  END IF;

  accepting := OLD.assigned_to IS NULL
    AND NEW.assigned_to = actor_id
    AND OLD.status = 'open'
    AND NEW.status = 'in_progress';

  taking_over := actor_role = 'admin'::public.user_role
    AND OLD.assigned_to IS DISTINCT FROM actor_id
    AND NEW.assigned_to = actor_id
    AND NEW.status = OLD.status;

  IF NOT accepting
    AND NOT taking_over
    AND OLD.assigned_to IS DISTINCT FROM actor_id THEN
    RAISE EXCEPTION 'Only the assigned staff member can update this ticket'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.requester_id IS DISTINCT FROM OLD.requester_id
    OR NEW.order_id IS DISTINCT FROM OLD.order_id
    OR NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'Ticket requester, order and creator cannot be changed'
      USING ERRCODE = '23514';
  END IF;

  IF NEW.assigned_to IS NOT NULL THEN
    SELECT role INTO assignee_role
    FROM public.users
    WHERE id = NEW.assigned_to;
    IF assignee_role NOT IN (
      'support'::public.user_role,
      'admin'::public.user_role
    ) THEN
      RAISE EXCEPTION 'Ticket assignee must be Support or Admin'
        USING ERRCODE = '23514';
    END IF;
  END IF;

  IF NEW.status IS DISTINCT FROM OLD.status
    AND NOT accepting
    AND NOT taking_over THEN
    IF NOT (
      (OLD.status = 'open' AND NEW.status IN ('in_progress', 'closed'))
      OR (OLD.status = 'in_progress' AND NEW.status IN (
        'waiting_customer', 'waiting_admin', 'resolved', 'closed'
      ))
      OR (OLD.status = 'waiting_customer' AND NEW.status IN (
        'in_progress', 'resolved', 'closed'
      ))
      OR (OLD.status = 'waiting_admin' AND NEW.status IN (
        'in_progress', 'resolved', 'closed'
      ))
      OR (OLD.status = 'resolved' AND NEW.status IN ('closed', 'in_progress'))
      OR (OLD.status = 'closed' AND NEW.status = 'in_progress')
    ) THEN
      RAISE EXCEPTION 'Invalid support ticket status transition: % -> %',
        OLD.status, NEW.status
        USING ERRCODE = '23514';
    END IF;
  END IF;

  IF NEW.status IN ('resolved', 'closed') THEN
    IF NEW.resolution IS NULL OR char_length(trim(NEW.resolution)) < 3 THEN
      RAISE EXCEPTION 'Resolution is required when closing a ticket'
        USING ERRCODE = '23514';
    END IF;
    NEW.resolved_at := COALESCE(OLD.resolved_at, now());
  ELSE
    NEW.resolved_at := NULL;
  END IF;

  NEW.updated_at := now();
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.validate_support_ticket_write() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION private.auto_close_support_tickets_on_order_finish()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  rec record;
  status_label text;
BEGIN
  IF NEW.status::text NOT IN ('delivered', 'cancelled', 'returned')
     OR NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  -- Giữ hồ sơ nếu đơn còn nghĩa vụ hoàn hàng hoặc bàn giao đang mở.
  IF EXISTS (
    SELECT 1
    FROM public.risk_report_interventions i
    WHERE i.order_id = NEW.id
      AND i.state IN ('return_required', 'handoff_required')
  ) THEN
    RETURN NEW;
  END IF;

  status_label := CASE NEW.status::text
    WHEN 'delivered' THEN 'Đã giao thành công'
    WHEN 'cancelled' THEN 'Đã hủy'
    WHEN 'returned' THEN 'Đã hoàn hàng'
    ELSE NEW.status::text
  END;

  FOR rec IN
    SELECT t.id
    FROM public.support_tickets t
    WHERE t.order_id = NEW.id
      AND t.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
      AND t.risk_report_id IS NULL
      AND NOT private.is_appeal_support_subject(t.subject)
  LOOP
    PERFORM set_config('giaohang.auto_close_order_ticket', rec.id::text, true);
    UPDATE public.support_tickets
    SET status = 'resolved',
        resolution = format(
          'Đơn hàng đã kết thúc (%s), hệ thống tự động đóng hồ sơ hỗ trợ.',
          status_label
        )
    WHERE id = rec.id;
  END LOOP;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.auto_close_support_tickets_on_order_finish() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS orders_auto_close_support_tickets ON public.orders;
CREATE TRIGGER orders_auto_close_support_tickets
  AFTER UPDATE OF status ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION private.auto_close_support_tickets_on_order_finish();

-- Đóng các hồ sơ hỗ trợ đơn thông thường đang mở của các đơn đã kết thúc trước đó.
DO $$
DECLARE
  rec record;
  status_label text;
BEGIN
  FOR rec IN
    SELECT t.id, o.status::text AS order_status
    FROM public.support_tickets t
    JOIN public.orders o ON o.id = t.order_id
    WHERE o.status::text IN ('delivered', 'cancelled', 'returned')
      AND t.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
      AND t.risk_report_id IS NULL
      AND NOT private.is_appeal_support_subject(t.subject)
      AND NOT EXISTS (
        SELECT 1
        FROM public.risk_report_interventions i
        WHERE i.order_id = o.id
          AND i.state IN ('return_required', 'handoff_required')
      )
  LOOP
    status_label := CASE rec.order_status
      WHEN 'delivered' THEN 'Đã giao thành công'
      WHEN 'cancelled' THEN 'Đã hủy'
      WHEN 'returned' THEN 'Đã hoàn hàng'
      ELSE rec.order_status
    END;
    PERFORM set_config('giaohang.auto_close_order_ticket', rec.id::text, true);
    UPDATE public.support_tickets
    SET status = 'resolved',
        resolution = format(
          'Đơn hàng đã kết thúc (%s), hệ thống tự động đóng hồ sơ hỗ trợ.',
          status_label
        )
    WHERE id = rec.id;
  END LOOP;
END;
$$;
