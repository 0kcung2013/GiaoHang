-- Guard new feedback at the write boundary, including old clients and direct
-- ticket inserts. Existing reviews, conversations and staff cases stay usable.
CREATE FUNCTION private.enforce_customer_order_feedback_window()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM public.orders AS o
    WHERE o.id = NEW.order_id
      AND o.status = 'delivered'
      AND (TG_TABLE_NAME <> 'support_tickets' OR o.customer_id = auth.uid())
      AND (
        o.actual_delivered_at IS NULL
        OR clock_timestamp() >= o.actual_delivered_at + interval '168 hours'
      )
  ) THEN
    RAISE EXCEPTION 'CUSTOMER_ORDER_FEEDBACK_EXPIRED' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.enforce_customer_order_feedback_window()
  FROM PUBLIC, anon, authenticated, service_role;

CREATE TRIGGER reviews_customer_feedback_window
  BEFORE INSERT ON public.reviews
  FOR EACH ROW WHEN (NEW.direction = 'customer_to_driver')
  EXECUTE FUNCTION private.enforce_customer_order_feedback_window();

CREATE TRIGGER risk_reports_customer_feedback_window
  BEFORE INSERT ON public.risk_reports
  FOR EACH ROW WHEN (
    NEW.source = 'manual' AND NEW.reporter_role_snapshot = 'customer'
  )
  EXECUTE FUNCTION private.enforce_customer_order_feedback_window();

CREATE TRIGGER support_tickets_customer_feedback_window
  BEFORE INSERT ON public.support_tickets
  FOR EACH ROW WHEN (
    NEW.order_id IS NOT NULL AND NEW.requester_id = auth.uid()
  )
  EXECUTE FUNCTION private.enforce_customer_order_feedback_window();
