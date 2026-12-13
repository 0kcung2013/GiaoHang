-- Auto-close open risk reports, lingering cargo interventions, and unattended
-- monitoring tickets when an order completes delivery (`delivered`) or physical
-- return (`returned`). Preserves full audit trail in `risk_report_events`.

CREATE OR REPLACE FUNCTION private.auto_resolve_incidents_on_terminal_order(
  p_order_id uuid DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_report record;
  v_resolved integer := 0;
  v_note text;
BEGIN
  -- 1. Release any lingering cargo-hold interventions on terminal orders.
  UPDATE public.risk_report_interventions AS i
  SET
    state = 'released',
    driver_released_at = COALESCE(i.driver_released_at, clock_timestamp()),
    updated_at = clock_timestamp()
  FROM public.orders AS o
  WHERE i.order_id = o.id
    AND (p_order_id IS NULL OR o.id = p_order_id)
    AND o.status IN (
      'delivered'::public.order_status,
      'returned'::public.order_status
    )
    AND i.state IN ('return_required', 'handoff_required');

  -- 2. Resolve open/in-progress risk reports linked to completed/returned orders.
  FOR v_report IN
    SELECT r.id, r.status AS from_status, o.status AS order_status
    FROM public.risk_reports AS r
    JOIN public.orders AS o ON o.id = r.order_id
    WHERE (p_order_id IS NULL OR r.order_id = p_order_id)
      AND o.status IN (
        'delivered'::public.order_status,
        'returned'::public.order_status
      )
      AND r.status NOT IN ('resolved', 'dismissed')
    FOR UPDATE OF r SKIP LOCKED
  LOOP
    v_note := CASE
      WHEN v_report.order_status = 'returned'::public.order_status
        THEN 'Đơn hàng đã hoàn hàng thành công; hệ thống tự động kết thúc sự cố liên quan.'
      ELSE 'Đơn hàng đã giao thành công; hệ thống tự động kết thúc sự cố liên quan.'
    END;

    UPDATE public.risk_reports
    SET
      status = 'resolved',
      resolution = COALESCE(NULLIF(trim(resolution), ''), v_note),
      resolved_at = COALESCE(resolved_at, clock_timestamp()),
      updated_at = clock_timestamp()
    WHERE id = v_report.id;

    INSERT INTO public.risk_report_events (
      risk_report_id,
      actor_id,
      event_type,
      from_status,
      to_status,
      details
    ) VALUES (
      v_report.id,
      NULL,
      'status_changed',
      v_report.from_status,
      'resolved',
      jsonb_build_object(
        'auto_resolved', true,
        'reason', 'order_terminal_auto_resolved',
        'order_status', v_report.order_status::text,
        'resolution', v_note
      )
    );

    v_resolved := v_resolved + 1;
  END LOOP;

  RETURN v_resolved;
END;
$$;

REVOKE ALL ON FUNCTION private.auto_resolve_incidents_on_terminal_order(uuid)
  FROM public, anon, authenticated, service_role;

-- Extend unattended monitoring ticket cleanup to also cover `returned` orders.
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
        'returned'::public.order_status,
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
        WHEN v_row.order_status = 'returned'::public.order_status
          THEN 'Đơn hàng đã hoàn hàng thành công; hệ thống tự động đóng cảnh báo giám sát.'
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
  IF NEW.status IN (
    'delivered'::public.order_status,
    'returned'::public.order_status
  ) THEN
    PERFORM private.auto_resolve_incidents_on_terminal_order(NEW.id);
  END IF;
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
    'returned'::public.order_status,
    'cancelled'::public.order_status
  )
)
EXECUTE FUNCTION private.close_monitoring_tickets_on_order_terminal();

-- Self-healing ticket completion guard: if the order is already delivered or
-- returned, auto-resolve any lingering linked incidents before validating.
CREATE OR REPLACE FUNCTION private.guard_support_ticket_completion()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  linked_status text;
  v_order_status public.order_status;
BEGIN
  IF NEW.status NOT IN ('resolved', 'closed') OR NEW.status = OLD.status THEN
    RETURN NEW;
  END IF;

  IF NEW.order_id IS NOT NULL THEN
    SELECT status INTO v_order_status
    FROM public.orders
    WHERE id = NEW.order_id;
    IF v_order_status IN (
      'delivered'::public.order_status,
      'returned'::public.order_status
    ) THEN
      PERFORM private.auto_resolve_incidents_on_terminal_order(NEW.order_id);
    END IF;
  END IF;

  IF NEW.risk_report_id IS NOT NULL THEN
    SELECT status INTO linked_status
    FROM public.risk_reports
    WHERE id = NEW.risk_report_id
    FOR UPDATE;
    IF linked_status NOT IN ('resolved', 'dismissed') THEN
      RAISE EXCEPTION 'Hãy xử lý xong sự cố liên quan trước khi kết thúc yêu cầu.'
        USING ERRCODE = '23514';
    END IF;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.risk_report_interventions i
    WHERE i.order_id = NEW.order_id
      AND i.state IN ('return_required', 'handoff_required')
  ) THEN
    RAISE EXCEPTION 'Chưa thể kết thúc: hàng đang chờ hoàn hoặc bàn giao.'
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.guard_support_ticket_completion()
  FROM PUBLIC, anon, authenticated;

-- Initial sweep for already delivered/returned orders with stuck incidents.
SELECT private.auto_resolve_incidents_on_terminal_order(NULL);
SELECT private.close_terminal_monitoring_tickets(NULL);
