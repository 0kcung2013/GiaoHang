-- Memberships have an independent invitation/revocation lifecycle.
-- Audit events must survive revocation and are never a second wallet ledger.
CREATE TABLE public.business_memberships (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 owner_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
 member_id uuid REFERENCES public.users(id) ON DELETE RESTRICT,
 invited_email text NOT NULL CHECK (invited_email = lower(btrim(invited_email)) AND length(invited_email) BETWEEN 3 AND 254),
 status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','declined','revoked')),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 CHECK(owner_id IS DISTINCT FROM member_id)
);
CREATE UNIQUE INDEX business_memberships_open_email ON public.business_memberships(owner_id,invited_email) WHERE status IN ('pending','active');
CREATE UNIQUE INDEX business_memberships_active_member ON public.business_memberships(member_id) WHERE status='active';
CREATE INDEX business_memberships_member ON public.business_memberships(member_id,created_at DESC);
CREATE INDEX business_memberships_email ON public.business_memberships(invited_email,created_at DESC) WHERE status='pending';
CREATE TABLE public.business_audit_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 owner_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
 actor_id uuid REFERENCES public.users(id) ON DELETE RESTRICT,
 actor_name text NOT NULL,
 event_type text NOT NULL,
 membership_id uuid REFERENCES public.business_memberships(id) ON DELETE RESTRICT,
 order_id uuid REFERENCES public.orders(id) ON DELETE RESTRICT,
 transaction_id uuid REFERENCES public.customer_wallet_transactions(id) ON DELETE RESTRICT,
 details jsonb NOT NULL DEFAULT '{}'::jsonb CHECK(jsonb_typeof(details)='object'),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX business_audit_owner_time ON public.business_audit_events(owner_id,created_at DESC,id DESC);
CREATE INDEX business_audit_order ON public.business_audit_events(order_id) WHERE order_id IS NOT NULL;
CREATE INDEX business_audit_membership ON public.business_audit_events(membership_id) WHERE membership_id IS NOT NULL;
CREATE INDEX business_audit_transaction ON public.business_audit_events(transaction_id) WHERE transaction_id IS NOT NULL;
ALTER TABLE public.business_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_audit_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.business_memberships,public.business_audit_events FROM PUBLIC,anon,authenticated,service_role;
-- Access only through narrowly scoped invoker RPCs backed by checked private functions.
CREATE POLICY business_memberships_no_direct_access ON public.business_memberships AS RESTRICTIVE FOR ALL TO authenticated USING(false) WITH CHECK(false);
CREATE POLICY business_audit_no_direct_access ON public.business_audit_events AS RESTRICTIVE FOR ALL TO authenticated USING(false) WITH CHECK(false);

CREATE FUNCTION private.business_owner(p_actor uuid) RETURNS uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $fn$
 SELECT CASE WHEN u.customer_type='business' THEN u.id ELSE
   (SELECT m.owner_id FROM public.business_memberships m WHERE m.member_id=u.id AND m.status='active') END
 FROM public.users u WHERE u.id=p_actor AND u.role='customer' AND private.account_enabled(u.id);
$fn$;
REVOKE ALL ON FUNCTION private.business_owner(uuid) FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.business_event(p_owner uuid,p_event text,p_membership uuid DEFAULT NULL,p_order uuid DEFAULT NULL,p_transaction uuid DEFAULT NULL,p_details jsonb DEFAULT '{}') RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path='' AS $fn$
 INSERT INTO public.business_audit_events(owner_id,actor_id,actor_name,event_type,membership_id,order_id,transaction_id,details)
 VALUES(p_owner,auth.uid(),COALESCE((SELECT full_name FROM public.users WHERE id=auth.uid()),'System'),p_event,p_membership,p_order,p_transaction,p_details);
$fn$;
REVOKE ALL ON FUNCTION private.business_event(uuid,text,uuid,uuid,uuid,jsonb) FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.business_membership_command(p_action text,p_email text DEFAULT NULL,p_membership_id uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE actor uuid:=private.customer_wallet_pin_actor(); owner uuid; row public.business_memberships;
 verified_email text; normalized text:=lower(btrim(p_email));
BEGIN
 -- Serialise invitation acceptance for one person, including parallel invitations.
 PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('business-member:'||actor::text,0));
 IF p_action='invite' THEN
   IF NOT EXISTS(SELECT 1 FROM public.users WHERE id=actor AND customer_type='business') THEN
     RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
   IF normalized IS NULL OR length(normalized)>254 OR normalized !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$' THEN
     RAISE EXCEPTION 'BUSINESS_EMAIL_INVALID' USING ERRCODE='22023'; END IF;
   IF EXISTS(SELECT 1 FROM auth.users WHERE id=actor AND lower(email)=normalized) THEN
     RAISE EXCEPTION 'BUSINESS_SELF_INVITE' USING ERRCODE='22023'; END IF;
   PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('business-invite:'||actor::text||':'||normalized,0));
   SELECT * INTO row FROM public.business_memberships WHERE owner_id=actor AND invited_email=normalized AND status IN ('pending','active');
   IF FOUND THEN RETURN to_jsonb(row); END IF;
   INSERT INTO public.business_memberships(owner_id,invited_email) VALUES(actor,normalized) RETURNING * INTO row;
 ELSIF p_action IN ('accept','decline','revoke') THEN
   SELECT * INTO row FROM public.business_memberships WHERE id=p_membership_id FOR UPDATE;
   IF NOT FOUND THEN RAISE EXCEPTION 'BUSINESS_INVITATION_UNAVAILABLE' USING ERRCODE='42501'; END IF;
   IF p_action='revoke' THEN
     IF row.owner_id<>actor THEN RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
     IF row.status='revoked' THEN RETURN to_jsonb(row); END IF;
     IF row.status NOT IN ('pending','active') THEN RAISE EXCEPTION 'BUSINESS_INVITATION_UNAVAILABLE'; END IF;
   ELSE
     SELECT lower(email) INTO verified_email FROM auth.users WHERE id=actor AND email_confirmed_at IS NOT NULL;
     IF verified_email IS NULL OR verified_email<>row.invited_email OR row.owner_id=actor THEN
       RAISE EXCEPTION 'BUSINESS_INVITATION_UNAVAILABLE' USING ERRCODE='42501'; END IF;
     IF row.status='active' AND row.member_id=actor AND p_action='accept' THEN RETURN to_jsonb(row); END IF;
     IF row.status<>'pending' THEN RAISE EXCEPTION 'BUSINESS_INVITATION_UNAVAILABLE'; END IF;
     IF NOT private.account_enabled(row.owner_id) THEN RAISE EXCEPTION 'BUSINESS_OWNER_UNAVAILABLE'; END IF;
     IF p_action='accept' AND (private.business_owner(actor) IS NOT NULL) THEN RAISE EXCEPTION 'BUSINESS_ALREADY_JOINED'; END IF;
   END IF;
   UPDATE public.business_memberships SET
     status=CASE p_action WHEN 'accept' THEN 'active' WHEN 'decline' THEN 'declined' ELSE 'revoked' END,
     member_id=CASE WHEN p_action='accept' THEN actor ELSE member_id END,updated_at=clock_timestamp()
   WHERE id=row.id RETURNING * INTO row;
 ELSE RAISE EXCEPTION 'BUSINESS_ACTION_INVALID' USING ERRCODE='22023'; END IF;
 PERFORM private.business_event(row.owner_id,'membership_'||p_action,row.id,NULL,NULL,
   jsonb_build_object('email',row.invited_email,'member_id',row.member_id,'status',row.status));
 RETURN to_jsonb(row);
END;
$fn$;

CREATE FUNCTION private.get_business_workspace() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $fn$
DECLARE actor uuid:=private.customer_wallet_pin_actor(); owner uuid:=private.business_owner(actor); result jsonb; verified_email text;
BEGIN
 SELECT lower(email) INTO verified_email FROM auth.users WHERE id=actor AND email_confirmed_at IS NOT NULL;
 result:=jsonb_build_object('owner_id',owner,'is_owner',COALESCE(owner=actor,false),
   'business_name',(SELECT business_name FROM public.users WHERE id=owner),
   'invitations',COALESCE((SELECT jsonb_agg(to_jsonb(m)||jsonb_build_object('business_name',u.business_name) ORDER BY m.created_at DESC)
     FROM public.business_memberships m JOIN public.users u ON u.id=m.owner_id
     WHERE m.invited_email=verified_email AND m.status='pending' AND private.account_enabled(m.owner_id)),'[]'::jsonb));
 IF owner=actor THEN
   result:=result||jsonb_build_object('members',COALESCE((SELECT jsonb_agg(to_jsonb(m) ORDER BY m.created_at DESC)
     FROM public.business_memberships m WHERE m.owner_id=actor AND m.status IN ('pending','active','revoked')),'[]'::jsonb));
 END IF;
 RETURN result;
END;
$fn$;

CREATE FUNCTION public.business_membership_command(p_action text,p_email text DEFAULT NULL,p_membership_id uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE sql SECURITY INVOKER SET search_path='' AS $fn$ SELECT private.business_membership_command(p_action,p_email,p_membership_id); $fn$;
CREATE FUNCTION public.get_business_workspace() RETURNS jsonb
LANGUAGE sql SECURITY INVOKER SET search_path='' AS $fn$ SELECT private.get_business_workspace(); $fn$;
REVOKE ALL ON FUNCTION private.business_membership_command(text,text,uuid),private.get_business_workspace(),public.business_membership_command(text,text,uuid),public.get_business_workspace() FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION private.business_membership_command(text,text,uuid),private.get_business_workspace(),public.business_membership_command(text,text,uuid),public.get_business_workspace() TO authenticated;
