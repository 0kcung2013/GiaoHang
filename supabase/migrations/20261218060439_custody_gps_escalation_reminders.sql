-- Nhắc CSKH/Admin ở phút 30 và phút 60 cho vụ "Mất GPS khi đang giữ hàng".
-- Người dùng duyệt ngày 2026-12-18 (docs/handoff/support_custody_gps_escalation.md).
--
-- Không tạo bảng/cột mới, không đổi RLS:
-- - Trạng thái từng bước đọc từ support_tickets.first_response_at và ghi chú nội bộ
--   có tiền tố cố định do Operations Web ghi ([Đã báo Admin], [Kết luận xác minh]).
-- - Mỗi mốc nhắc đúng một lần: đánh dấu bằng tin hệ thống nội bộ trên kênh Tài xế
--   ([Nhắc phút 30] / [Nhắc phút 60]) và gửi notifications loại support_ticket_sla_overdue.
-- - Không tự thu hồi tài xế, không đổi trạng thái hồ sơ hay đơn hàng.
-- - Không hồi tố: chỉ xét hồ sơ tạo từ thời điểm triển khai trở đi.

CREATE OR REPLACE FUNCTION private.remind_custody_escalation(
  p_now timestamptz DEFAULT clock_timestamp()
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  c_subject constant text := 'Giám sát: mất GPS khi đang giữ hàng';
  c_rollout constant timestamptz := '2026-12-18 06:00:00+00';
  v_ticket record;
  v_customer_notified boolean;
  v_admin_noted boolean;
  v_verdict text;
  v_step integer;
  v_marker text;
  v_body text;
  v_title text;
  v_user uuid;
  v_count integer := 0;
BEGIN
  FOR v_ticket IN
    SELECT t.id, t.order_id, t.requester_id, t.assigned_to, t.created_at
    FROM public.support_tickets AS t
    JOIN public.users AS u ON u.id = t.requester_id
    WHERE t.subject = c_subject
      AND u.role = 'driver'::public.user_role
      AND t.status NOT IN ('resolved', 'closed')
      AND t.created_at >= c_rollout
      AND t.created_at <= p_now - interval '30 minutes'
    ORDER BY t.created_at
    FOR UPDATE OF t SKIP LOCKED
  LOOP
    -- Kết luận mới nhất do CSKH ghi trên kênh Tài xế.
    SELECT m.body INTO v_verdict
    FROM public.case_messages AS m
    WHERE m.ticket_id = v_ticket.id
      AND m.visibility = 'internal'
      AND m.sender_role_snapshot IN ('support', 'admin')
      AND m.body LIKE '[Kết luận xác minh]%'
    ORDER BY m.created_at DESC
    LIMIT 1;

    -- Hàng an toàn: dừng mọi bước leo thang.
    CONTINUE WHEN v_verdict LIKE '[Kết luận xác minh] Hàng an toàn%';

    SELECT EXISTS (
      SELECT 1
      FROM public.support_tickets AS c
      JOIN public.users AS cu ON cu.id = c.requester_id
      WHERE c.order_id = v_ticket.order_id
        AND c.subject = c_subject
        AND cu.role = 'customer'::public.user_role
        AND c.first_response_at IS NOT NULL
    ) INTO v_customer_notified;
    SELECT EXISTS (
      SELECT 1 FROM public.case_messages AS m
      WHERE m.ticket_id = v_ticket.id
        AND m.visibility = 'internal'
        AND m.sender_role_snapshot IN ('support', 'admin')
        AND m.body LIKE '[Đã báo Admin]%'
    ) INTO v_admin_noted;

    -- Gửi theo thứ tự mốc: phút 30 trước, phút 60 ở lượt sau nếu vẫn cần.
    v_step := NULL;
    IF NOT (v_customer_notified AND v_admin_noted)
       AND NOT EXISTS (
         SELECT 1 FROM public.case_messages AS m
         WHERE m.ticket_id = v_ticket.id
           AND m.sender_role_snapshot = 'system'
           AND m.body LIKE '[Nhắc phút 30]%'
       ) THEN
      v_step := 30;
    ELSIF v_ticket.created_at <= p_now - interval '60 minutes'
       AND (v_verdict IS NULL
            OR v_verdict LIKE '[Kết luận xác minh] Chưa liên lạc được%')
       AND NOT EXISTS (
         SELECT 1 FROM public.case_messages AS m
         WHERE m.ticket_id = v_ticket.id
           AND m.sender_role_snapshot = 'system'
           AND m.body LIKE '[Nhắc phút 60]%'
       ) THEN
      v_step := 60;
    END IF;

    CONTINUE WHEN v_step IS NULL;

    IF v_step = 30 THEN
      v_marker := '[Nhắc phút 30]';
      v_title := 'Mất GPS khi giữ hàng: cần báo khách và Admin';
      v_body := 'Đã 30 phút từ khi phát hiện mất GPS khi tài xế đang giữ hàng. '
        || CASE WHEN NOT v_customer_notified THEN 'Chưa báo khách. ' ELSE '' END
        || CASE WHEN NOT v_admin_noted THEN 'Chưa ghi đã báo Admin.' ELSE '' END;
    ELSE
      v_marker := '[Nhắc phút 60]';
      v_title := 'Mất GPS khi giữ hàng: cân nhắc lập truy thu';
      v_body := 'Đã 60 phút mà chưa xác minh được hàng an toàn. '
        || 'Ghi kết luận xác minh; nếu nghi chiếm giữ thì lập truy thu.';
    END IF;

    INSERT INTO public.case_messages (
      ticket_id, sender_id, sender_role_snapshot, visibility, body
    ) VALUES (
      v_ticket.id, v_ticket.requester_id, 'system', 'internal',
      v_marker || ' ' || btrim(v_body)
    );

    -- CSKH phụ trách; nếu chưa ai nhận thì báo toàn bộ CSKH. Admin luôn được báo.
    FOR v_user IN
      SELECT id FROM public.users
      WHERE (v_ticket.assigned_to IS NOT NULL AND id = v_ticket.assigned_to)
         OR (v_ticket.assigned_to IS NULL AND role = 'support'::public.user_role)
         OR role = 'admin'::public.user_role
    LOOP
      PERFORM private.enqueue_linked_case_notification(
        v_user, v_title, btrim(v_body), 'support_ticket_sla_overdue',
        v_ticket.order_id, v_ticket.id
      );
    END LOOP;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION private.remind_custody_escalation(timestamptz) FROM PUBLIC;

SELECT cron.unschedule('remind-custody-escalation')
WHERE EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'remind-custody-escalation');

SELECT cron.schedule(
  'remind-custody-escalation',
  '* * * * *',
  'select private.remind_custody_escalation();'
);
