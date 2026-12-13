-- Tự động đóng hồ sơ hỗ trợ liên kết khi báo cáo sự cố rủi ro (risk_reports)
-- đã được xử lý xong (resolved / dismissed) và không còn nghĩa vụ hoàn/bàn giao hàng.

CREATE OR REPLACE FUNCTION private.auto_close_support_tickets_on_risk_finish()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  rec record;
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
  END LOOP;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.auto_close_support_tickets_on_risk_finish() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS risk_reports_auto_close_support_tickets ON public.risk_reports;
CREATE TRIGGER risk_reports_auto_close_support_tickets
  AFTER UPDATE OF status ON public.risk_reports
  FOR EACH ROW
  EXECUTE FUNCTION private.auto_close_support_tickets_on_risk_finish();

-- Đóng các hồ sơ hỗ trợ đang mở gắn với báo cáo sự cố đã resolved/dismissed trước đó.
DO $$
DECLARE
  rec record;
BEGIN
  FOR rec IN
    SELECT t.id
    FROM public.support_tickets t
    JOIN public.risk_reports r ON r.id = t.risk_report_id
    WHERE r.status::text IN ('resolved', 'dismissed')
      AND t.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
      AND NOT private.is_appeal_support_subject(t.subject)
      AND (
        t.order_id IS NULL
        OR NOT EXISTS (
          SELECT 1
          FROM public.risk_report_interventions i
          WHERE i.order_id = t.order_id
            AND i.state IN ('return_required', 'handoff_required')
        )
      )
  LOOP
    PERFORM set_config('giaohang.auto_close_order_ticket', rec.id::text, true);
    UPDATE public.support_tickets
    SET status = 'resolved',
        resolution = 'Sự cố liên quan đã được xử lý xong, hệ thống tự động đóng hồ sơ hỗ trợ.'
    WHERE id = rec.id;
  END LOOP;
END;
$$;
