-- The order ticket BEFORE UPDATE guard can resolve a risk report, closing
-- another ticket before the original ticket reaches its write validator.
-- Save the caller's id and restore it immediately after each nested write.
-- A failed UPDATE aborts the transaction (including its local settings).
CREATE OR REPLACE FUNCTION private.auto_close_support_tickets_on_order_finish()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  rec record;
  previous_ticket text := current_setting('giaohang.auto_close_order_ticket', true);
  status_label text;
BEGIN
  IF NEW.status::text NOT IN ('delivered', 'cancelled', 'returned')
     OR NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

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
    LEFT JOIN public.risk_reports r ON r.id = t.risk_report_id
    WHERE t.order_id = NEW.id
      AND t.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
      AND (t.risk_report_id IS NULL OR r.status IN ('resolved', 'dismissed'))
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
    PERFORM set_config('giaohang.auto_close_order_ticket', coalesce(previous_ticket, ''), true);
  END LOOP;

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.auto_close_support_tickets_on_order_finish() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION private.auto_close_support_tickets_on_risk_finish()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  rec record;
  previous_ticket text := current_setting('giaohang.auto_close_order_ticket', true);
BEGIN
  IF NEW.status::text NOT IN ('resolved', 'dismissed')
     OR NEW.status IS NOT DISTINCT FROM OLD.status THEN
    RETURN NEW;
  END IF;

  IF NEW.order_id IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.risk_report_interventions i
    WHERE i.order_id = NEW.order_id
      AND i.state IN ('return_required', 'handoff_required')
  ) THEN
    RETURN NEW;
  END IF;

  FOR rec IN
    SELECT t.id
    FROM public.support_tickets t
    WHERE t.risk_report_id = NEW.id
      AND t.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
      AND NOT private.is_appeal_support_subject(t.subject)
  LOOP
    PERFORM set_config('giaohang.auto_close_order_ticket', rec.id::text, true);
    UPDATE public.support_tickets
    SET status = 'resolved',
        resolution = 'Sự cố liên quan đã được xử lý xong, hệ thống tự động đóng hồ sơ hỗ trợ.'
    WHERE id = rec.id;
    PERFORM set_config('giaohang.auto_close_order_ticket', coalesce(previous_ticket, ''), true);
  END LOOP;

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.auto_close_support_tickets_on_risk_finish() FROM PUBLIC, anon, authenticated;
