-- The shared app subject identifies this post-delivery case in the existing inbox.
CREATE UNIQUE INDEX support_tickets_one_open_missing_delivery
  ON public.support_tickets (order_id, requester_id)
  WHERE order_id IS NOT NULL
    AND btrim(subject) = 'Người nhận báo chưa nhận được hàng'
    AND status NOT IN ('resolved', 'closed');

CREATE FUNCTION private.guard_missing_delivery_support_ticket()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  delivered_at timestamptz;
BEGIN
  SELECT o.actual_delivered_at
  INTO delivered_at
  FROM public.orders AS o
  WHERE o.id = NEW.order_id
    AND o.status = 'delivered'
    AND NEW.requester_id IN (o.customer_id, o.business_owner_id);

  IF NOT FOUND THEN
    RAISE EXCEPTION 'MISSING_DELIVERY_ORDER_UNAVAILABLE' USING ERRCODE = '23514';
  END IF;

  IF NEW.requester_id = (SELECT auth.uid()) AND (
    delivered_at IS NULL OR clock_timestamp() >= delivered_at + interval '168 hours'
  ) THEN
    RAISE EXCEPTION 'CUSTOMER_ORDER_FEEDBACK_EXPIRED' USING ERRCODE = '23514';
  END IF;

  NEW.subject := btrim(NEW.subject);
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.guard_missing_delivery_support_ticket()
  FROM PUBLIC, anon, authenticated;

CREATE TRIGGER zz_support_tickets_missing_delivery
BEFORE INSERT ON public.support_tickets
FOR EACH ROW
WHEN (btrim(NEW.subject) = 'Người nhận báo chưa nhận được hàng')
EXECUTE FUNCTION private.guard_missing_delivery_support_ticket();
