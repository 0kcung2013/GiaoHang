BEGIN;

-- The mobile position and the staff claim must use the same order.
CREATE FUNCTION private.support_live_intake_queue(p_as_of timestamptz)
RETURNS TABLE (ticket_id uuid, queue_position bigint)
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  SELECT ticket.id,
         row_number() OVER (
           ORDER BY
             CASE
               WHEN ticket.first_response_at IS NULL AND ticket.response_due_at <= p_as_of THEN 0
               WHEN ticket.first_response_at IS NULL AND ticket.response_due_at <= p_as_of + interval '5 minutes' THEN 1
               ELSE 2
             END,
             CASE ticket.priority WHEN 'high' THEN 0 WHEN 'normal' THEN 1 ELSE 2 END,
             ticket.created_at,
             ticket.id
         )
  FROM public.support_tickets AS ticket
  WHERE ticket.status = 'open'
    AND ticket.assigned_to IS NULL
    AND NOT CASE
      WHEN trim(ticket.subject) IN ('Giám sát: thu hồi phân công', 'Giám sát: tìm tài xế thay thế')
        AND ticket.risk_report_id IS NULL
        AND ticket.first_response_at IS NULL
      THEN EXISTS (
        SELECT 1
        FROM (
          SELECT COALESCE((
            SELECT msg.body FROM public.case_messages AS msg
            WHERE msg.ticket_id = ticket.id AND msg.visibility = 'public'
            ORDER BY msg.created_at DESC, msg.id DESC LIMIT 1
          ), ticket.message) AS body
        ) AS latest
        WHERE strpos(latest.body, 'Chưa nhận hàng. Hệ thống thu hồi phân công và tìm tài xế thay thế.') > 0
          AND strpos(latest.body, 'CSKH cần liên hệ xác minh') = 0
          AND NOT EXISTS (
            SELECT 1 FROM public.case_messages AS msg
            WHERE msg.ticket_id = ticket.id AND msg.sender_role_snapshot <> 'system'
          )
      )
      ELSE false
    END;
$$;

REVOKE ALL ON FUNCTION private.support_live_intake_queue(timestamptz)
  FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.support_ticket_queue_position(p_ticket_id uuid)
RETURNS bigint
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT queue.queue_position
  FROM private.support_live_intake_queue(statement_timestamp()) AS queue
  WHERE queue.ticket_id = p_ticket_id
    AND EXISTS (
      SELECT 1
      FROM public.support_tickets AS owner_ticket
      JOIN public.users AS requester ON requester.id = owner_ticket.requester_id
      WHERE owner_ticket.id = p_ticket_id
        AND owner_ticket.requester_id = (SELECT auth.uid())
        AND requester.role IN ('customer', 'driver')
    );
$$;

CREATE FUNCTION public.accept_next_support_ticket()
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_ticket_id uuid;
BEGIN
  PERFORM private.require_risk_staff();

  SELECT ticket.id INTO v_ticket_id
  FROM private.support_live_intake_queue(statement_timestamp()) AS queue
  JOIN public.support_tickets AS ticket ON ticket.id = queue.ticket_id
  WHERE ticket.status = 'open' AND ticket.assigned_to IS NULL
  ORDER BY queue.queue_position
  LIMIT 1
  FOR UPDATE OF ticket SKIP LOCKED;

  IF v_ticket_id IS NOT NULL THEN
    PERFORM public.accept_support_ticket(v_ticket_id);
  END IF;
  RETURN v_ticket_id;
END;
$$;

REVOKE ALL ON FUNCTION public.support_ticket_queue_position(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.accept_next_support_ticket() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.support_ticket_queue_position(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.accept_next_support_ticket() TO authenticated;

COMMIT;
