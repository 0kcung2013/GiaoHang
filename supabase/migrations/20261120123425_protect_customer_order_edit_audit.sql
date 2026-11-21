CREATE FUNCTION private.guard_order_log_edit_audit() RETURNS trigger
LANGUAGE plpgsql SET search_path='' AS $fn$
BEGIN
  IF current_user IN ('anon','authenticated') AND
    (NEW.details IS NOT NULL OR NEW.title='Khách hàng chỉnh sửa đơn') THEN
    RAISE EXCEPTION 'ORDER_EDIT_AUDIT_SERVER_OWNED' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END; $fn$;
REVOKE ALL ON FUNCTION private.guard_order_log_edit_audit() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER order_logs_guard_edit_audit BEFORE INSERT OR UPDATE ON public.order_status_logs
FOR EACH ROW EXECUTE FUNCTION private.guard_order_log_edit_audit();
COMMENT ON COLUMN public.order_status_logs.details IS
  'Server-managed structured audit details; customer amendments record before/after values.';
