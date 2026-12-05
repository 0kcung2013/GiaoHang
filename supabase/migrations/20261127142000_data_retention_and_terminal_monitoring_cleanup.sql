-- Tiered data retention & automatic closure of unattended monitoring tickets on
-- terminal orders (delivered/cancelled).
--
-- Scope approved by user on 2026-11-27:
-- 1. Auto-close open, unattended monitoring tickets ('Giám sát:%') when their
--    order reaches delivered/cancelled (preserving audit trail as 'resolved',
--    never hard-deleting tickets, and never closing cases with human replies,
--    staff assignment, or open risk reports/interventions).
-- 2. Nightly pg_cron cleanup (14-day retention) for read non-announcement
--    notifications (>14d read, >30d unread) and unlinked failed/expired
--    order_payment_sessions (>14d).

CREATE INDEX IF NOT EXISTS notifications_cleanup_idx
  ON public.notifications (created_at, id)
  WHERE system_announcement_id IS NULL;

CREATE INDEX IF NOT EXISTS order_payment_sessions_cleanup_idx
  ON public.order_payment_sessions (updated_at, id)
  WHERE status IN ('failed', 'expired') AND order_id IS NULL;

CREATE OR REPLACE FUNCTION private.validate_support_ticket_write()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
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

  -- Internal monitor context is set only by the private creator, never by a client RPC.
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

  -- Internal terminal-order auto-close context set only by private.close_terminal_monitoring_tickets.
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

  -- A requester may only touch the activity timestamp and, when replying,
  -- move a waiting case back into the active queue.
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
$$;

CREATE OR REPLACE FUNCTION private.close_terminal_monitoring_tickets(
  p_order_id uuid DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_row record;
  v_closed integer := 0;
BEGIN
  FOR v_row IN
    SELECT t.id, o.status AS order_status
    FROM public.support_tickets AS t
    JOIN public.orders AS o ON o.id = t.order_id
    WHERE (p_order_id IS NULL OR t.order_id = p_order_id)
      AND t.status = 'open'
      AND t.assigned_to IS NULL
      AND t.risk_report_id IS NULL
      AND t.subject LIKE 'Giám sát:%'
      AND o.status IN (
        'delivered'::public.order_status,
        'cancelled'::public.order_status
      )
      AND NOT EXISTS (
        SELECT 1
        FROM public.case_messages AS m
        WHERE m.ticket_id = t.id
          AND m.sender_role_snapshot <> 'system'
      )
      AND NOT EXISTS (
        SELECT 1
        FROM public.risk_reports AS r
        WHERE r.order_id = t.order_id
          AND r.status NOT IN ('resolved', 'dismissed')
      )
      AND NOT EXISTS (
        SELECT 1
        FROM public.risk_report_interventions AS i
        WHERE i.order_id = t.order_id
          AND i.state IN ('return_required', 'handoff_required')
      )
    FOR UPDATE OF t SKIP LOCKED
  LOOP
    PERFORM set_config(
      'giaohang.auto_close_monitoring_ticket',
      v_row.id::text,
      true
    );
    UPDATE public.support_tickets
    SET
      status = 'resolved',
      resolved_at = now(),
      resolution = CASE
        WHEN v_row.order_status = 'delivered'::public.order_status
          THEN 'Đơn hàng đã giao thành công; hệ thống tự động đóng cảnh báo giám sát.'
        ELSE 'Đơn hàng đã hủy; hệ thống tự động đóng cảnh báo giám sát.'
      END
    WHERE id = v_row.id;
    v_closed := v_closed + 1;
  END LOOP;

  RETURN v_closed;
END;
$$;

REVOKE ALL ON FUNCTION private.close_terminal_monitoring_tickets(uuid)
  FROM public, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION private.close_monitoring_tickets_on_order_terminal()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  PERFORM private.close_terminal_monitoring_tickets(NEW.id);
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.close_monitoring_tickets_on_order_terminal()
  FROM public, anon, authenticated, service_role;

DROP TRIGGER IF EXISTS orders_close_terminal_monitoring_tickets ON public.orders;
CREATE TRIGGER orders_close_terminal_monitoring_tickets
AFTER UPDATE OF status ON public.orders
FOR EACH ROW
WHEN (
  OLD.status IS DISTINCT FROM NEW.status
  AND NEW.status IN (
    'delivered'::public.order_status,
    'cancelled'::public.order_status
  )
)
EXECUTE FUNCTION private.close_monitoring_tickets_on_order_terminal();

CREATE OR REPLACE FUNCTION private.cleanup_expired_notifications(
  p_batch_size integer DEFAULT 2000
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  deleted_count integer;
BEGIN
  IF p_batch_size < 1 OR p_batch_size > 10000 THEN
    RAISE EXCEPTION 'Batch size must be between 1 and 10000'
      USING ERRCODE = '22023';
  END IF;

  WITH expired AS (
    SELECT n.id
    FROM public.notifications AS n
    WHERE n.system_announcement_id IS NULL
      AND (
        (n.is_read = true AND n.created_at < now() - interval '14 days')
        OR (n.is_read = false AND n.created_at < now() - interval '30 days')
      )
    ORDER BY n.created_at, n.id
    LIMIT p_batch_size
    FOR UPDATE SKIP LOCKED
  ), deleted AS (
    DELETE FROM public.notifications AS n
    USING expired
    WHERE n.id = expired.id
    RETURNING n.id
  )
  SELECT count(*) INTO deleted_count FROM deleted;

  RETURN deleted_count;
END;
$$;

REVOKE ALL ON FUNCTION private.cleanup_expired_notifications(integer)
  FROM public, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION private.cleanup_stale_payment_sessions(
  p_batch_size integer DEFAULT 1000
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  deleted_count integer;
BEGIN
  IF p_batch_size < 1 OR p_batch_size > 10000 THEN
    RAISE EXCEPTION 'Batch size must be between 1 and 10000'
      USING ERRCODE = '22023';
  END IF;

  WITH stale AS (
    SELECT s.id
    FROM public.order_payment_sessions AS s
    WHERE s.status IN ('failed', 'expired')
      AND s.order_id IS NULL
      AND s.updated_at < now() - interval '14 days'
    ORDER BY s.updated_at, s.id
    LIMIT p_batch_size
    FOR UPDATE SKIP LOCKED
  ), deleted AS (
    DELETE FROM public.order_payment_sessions AS s
    USING stale
    WHERE s.id = stale.id
    RETURNING s.id
  )
  SELECT count(*) INTO deleted_count FROM deleted;

  RETURN deleted_count;
END;
$$;

REVOKE ALL ON FUNCTION private.cleanup_stale_payment_sessions(integer)
  FROM public, anon, authenticated, service_role;

DO $$
DECLARE
  v_job_id bigint;
BEGIN
  FOR v_job_id IN
    SELECT jobid
    FROM cron.job
    WHERE jobname IN (
      'cleanup-expired-notifications',
      'cleanup-stale-payment-sessions',
      'close-terminal-monitoring-tickets'
    )
  LOOP
    PERFORM cron.unschedule(v_job_id);
  END LOOP;
END;
$$;

SELECT cron.schedule(
  'cleanup-expired-notifications',
  '20 3 * * *',
  'select private.cleanup_expired_notifications(2000);'
);

SELECT cron.schedule(
  'cleanup-stale-payment-sessions',
  '25 3 * * *',
  'select private.cleanup_stale_payment_sessions(1000);'
);

SELECT cron.schedule(
  'close-terminal-monitoring-tickets',
  '30 3 * * *',
  'select private.close_terminal_monitoring_tickets(null);'
);

-- Initial rollout sweep: close already-terminal unattended monitoring tickets
-- and purge notifications/stale payment sessions beyond their retention window.
SELECT private.close_terminal_monitoring_tickets(NULL);
SELECT private.cleanup_expired_notifications(5000);
SELECT private.cleanup_stale_payment_sessions(1000);
