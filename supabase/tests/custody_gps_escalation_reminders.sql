-- Kiểm tra nhắc phút 30/60 cho vụ "Mất GPS khi đang giữ hàng".
-- Chạy sau migration 20261218060439; toàn bộ dữ liệu thử bị rollback.
BEGIN;
SET LOCAL lock_timeout = '5s';

DO $$
DECLARE
  c_subject constant text := 'Giám sát: mất GPS khi đang giữ hàng';
  v_order uuid;
  v_driver uuid;
  v_customer uuid;
  v_staff uuid;
  v_driver_ticket uuid;
  v_customer_ticket uuid;
  v_base timestamptz := clock_timestamp();
  v_sent integer;
  v_notes integer;
BEGIN
  SELECT o.id, o.driver_id, o.customer_id INTO v_order, v_driver, v_customer
  FROM public.orders AS o
  JOIN public.users AS d ON d.id = o.driver_id AND d.role = 'driver'
  JOIN public.users AS c ON c.id = o.customer_id AND c.role = 'customer'
  LIMIT 1;
  SELECT id INTO v_staff FROM public.users WHERE role = 'support' LIMIT 1;
  IF v_order IS NULL OR v_staff IS NULL THEN
    RAISE EXCEPTION 'Cần ít nhất một đơn có tài xế/khách và một tài khoản CSKH';
  END IF;

  v_driver_ticket := private.create_monitoring_ticket(
    v_order, v_driver, c_subject, 'Fixture: mất GPS khi đã nhận hàng.');
  v_customer_ticket := private.create_monitoring_ticket(
    v_order, v_customer, c_subject, 'Fixture: mất GPS khi đã nhận hàng.');

  -- Trước phút 30: không nhắc.
  v_sent := private.remind_custody_escalation(v_base + interval '29 minutes');
  ASSERT NOT EXISTS (SELECT 1 FROM public.case_messages
    WHERE ticket_id = v_driver_ticket AND body LIKE '[Nhắc phút%'),
    'Không được nhắc trước phút 30';

  -- Phút 31: nhắc phút 30 đúng một lần, kèm thông báo.
  PERFORM private.remind_custody_escalation(v_base + interval '31 minutes');
  PERFORM private.remind_custody_escalation(v_base + interval '32 minutes');
  SELECT count(*) INTO v_notes FROM public.case_messages
  WHERE ticket_id = v_driver_ticket AND sender_role_snapshot = 'system'
    AND visibility = 'internal' AND body LIKE '[Nhắc phút 30]%';
  ASSERT v_notes = 1, 'Nhắc phút 30 phải đúng một lần, có ' || v_notes;
  ASSERT EXISTS (SELECT 1 FROM public.notifications
    WHERE support_ticket_id = v_driver_ticket
      AND type = 'support_ticket_sla_overdue'
      AND title LIKE 'Mất GPS khi giữ hàng:%'),
    'Phải có thông báo nhắc phút 30';
  ASSERT NOT EXISTS (SELECT 1 FROM public.case_messages
    WHERE ticket_id = v_customer_ticket AND body LIKE '[Nhắc phút%'),
    'Chỉ nhắc trên kênh Tài xế';

  -- Phút 61, kết luận "Chưa liên lạc được": nhắc phút 60 đúng một lần.
  INSERT INTO public.case_messages(ticket_id, sender_id, sender_role_snapshot, visibility, body)
  VALUES (v_driver_ticket, v_staff, 'support', 'internal',
    '[Kết luận xác minh] Chưa liên lạc được — gọi 2 lần');
  PERFORM private.remind_custody_escalation(v_base + interval '61 minutes');
  PERFORM private.remind_custody_escalation(v_base + interval '62 minutes');
  SELECT count(*) INTO v_notes FROM public.case_messages
  WHERE ticket_id = v_driver_ticket AND body LIKE '[Nhắc phút 60]%';
  ASSERT v_notes = 1, 'Nhắc phút 60 phải đúng một lần, có ' || v_notes;

  -- Hồ sơ khác: kết luận "Hàng an toàn" trước phút 30 thì không nhắc gì.
  -- Cùng transaction nên created_at trùng nhau: xóa kết luận cũ để chỉ còn một.
  DELETE FROM public.case_messages
  WHERE ticket_id = v_driver_ticket
    AND (body LIKE '[Nhắc phút%' OR body LIKE '[Kết luận xác minh]%');
  INSERT INTO public.case_messages(ticket_id, sender_id, sender_role_snapshot, visibility, body)
  VALUES (v_driver_ticket, v_staff, 'support', 'internal',
    '[Kết luận xác minh] Hàng an toàn — tài xế gọi lại');
  v_sent := private.remind_custody_escalation(v_base + interval '90 minutes');
  ASSERT NOT EXISTS (SELECT 1 FROM public.case_messages
    WHERE ticket_id = v_driver_ticket AND body LIKE '[Nhắc phút%'),
    'Hàng an toàn phải dừng nhắc';

  -- Hồ sơ đã đóng không bị nhắc.
  DELETE FROM public.case_messages
  WHERE ticket_id = v_driver_ticket AND body LIKE '[Kết luận xác minh] Hàng an toàn%';
  UPDATE public.support_tickets SET status = 'closed' WHERE id = v_driver_ticket;
  PERFORM private.remind_custody_escalation(v_base + interval '95 minutes');
  ASSERT NOT EXISTS (SELECT 1 FROM public.case_messages
    WHERE ticket_id = v_driver_ticket AND body LIKE '[Nhắc phút%'),
    'Hồ sơ đã đóng không được nhắc';

  RAISE NOTICE 'custody_gps_escalation_reminders: OK';
END;
$$;

ROLLBACK;
