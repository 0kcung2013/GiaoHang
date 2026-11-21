ALTER TABLE public.users ADD COLUMN business_employee_mode boolean NOT NULL DEFAULT false;

CREATE FUNCTION private.guard_employee_mode() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $f$
BEGIN
 IF NEW.business_employee_mode IS DISTINCT FROM OLD.business_employee_mode AND current_user NOT IN ('postgres','service_role','supabase_admin') THEN
  RAISE EXCEPTION 'EMPLOYEE_MODE_COMMAND_REQUIRED' USING ERRCODE='42501'; END IF;
 IF OLD.business_employee_mode AND NEW.customer_type IS DISTINCT FROM OLD.customer_type
 AND current_user NOT IN ('postgres','service_role','supabase_admin') THEN
  RAISE EXCEPTION 'EMPLOYEE_MEMBERSHIP_REQUIRED' USING ERRCODE='42501'; END IF;
 RETURN NEW;
END; $f$;
CREATE TRIGGER users_employee_mode_guard BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION private.guard_employee_mode();
REVOKE ALL ON FUNCTION private.guard_employee_mode() FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.choose_business_employee(p_enabled boolean) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $f$
DECLARE actor uuid:=private.customer_wallet_pin_actor(); profile public.users;
BEGIN
 PERFORM pg_advisory_xact_lock(hashtextextended('business-member:'||actor::text,0));
 SELECT * INTO profile FROM public.users WHERE id=actor FOR UPDATE;
 IF p_enabled IS NULL OR profile.customer_type IS NOT NULL OR EXISTS(SELECT 1 FROM public.business_memberships WHERE member_id=actor) THEN
  RAISE EXCEPTION 'EMPLOYEE_CHOICE_LOCKED' USING ERRCODE='42501'; END IF;
 IF p_enabled AND (EXISTS(SELECT 1 FROM public.orders WHERE customer_id=actor)
 OR EXISTS(SELECT 1 FROM public.order_payment_sessions WHERE customer_id=actor)) THEN
  RAISE EXCEPTION 'EMPLOYEE_CHOICE_LOCKED' USING ERRCODE='42501'; END IF;
 UPDATE public.users SET business_employee_mode=p_enabled WHERE id=actor;
END; $f$;
CREATE FUNCTION public.choose_business_employee(p_enabled boolean) RETURNS void LANGUAGE sql SECURITY INVOKER SET search_path='' AS $f$
 SELECT private.choose_business_employee(p_enabled);
$f$;
REVOKE ALL ON FUNCTION private.choose_business_employee(boolean),public.choose_business_employee(boolean) FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION private.choose_business_employee(boolean),public.choose_business_employee(boolean) TO authenticated;

CREATE FUNCTION private.complete_employee_profile() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $f$
BEGIN
 IF NEW.status='active' AND OLD.status IS DISTINCT FROM 'active' THEN
  UPDATE public.users SET customer_type='individual' WHERE id=NEW.member_id AND business_employee_mode AND customer_type IS NULL;
 END IF;
 RETURN NEW;
END; $f$;
CREATE TRIGGER membership_employee_profile BEFORE UPDATE ON public.business_memberships FOR EACH ROW EXECUTE FUNCTION private.complete_employee_profile();
REVOKE ALL ON FUNCTION private.complete_employee_profile() FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.require_employee_membership() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $f$
DECLARE employee_mode boolean;
BEGIN
 SELECT business_employee_mode INTO employee_mode FROM public.users WHERE id=NEW.customer_id FOR SHARE;
 IF employee_mode
 AND NOT EXISTS(SELECT 1 FROM public.business_memberships WHERE member_id=NEW.customer_id AND status='active') THEN
  RAISE EXCEPTION 'EMPLOYEE_MEMBERSHIP_REQUIRED' USING ERRCODE='42501'; END IF;
 RETURN NEW;
END; $f$;
CREATE TRIGGER orders_employee_membership BEFORE INSERT ON public.orders FOR EACH ROW EXECUTE FUNCTION private.require_employee_membership();
CREATE TRIGGER sessions_employee_membership BEFORE INSERT ON public.order_payment_sessions FOR EACH ROW EXECUTE FUNCTION private.require_employee_membership();
REVOKE ALL ON FUNCTION private.require_employee_membership() FROM PUBLIC,anon,authenticated,service_role;
