CREATE FUNCTION private.get_business_activity(p_owner_id uuid,p_kind text,p_start timestamptz,p_end timestamptz,p_actor_id uuid DEFAULT NULL,p_offset integer DEFAULT 0) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $fn$
DECLARE actor uuid:=auth.uid(); result jsonb;
BEGIN
 IF actor IS NULL OR NOT private.account_enabled(actor) OR NOT EXISTS(
  SELECT 1 FROM public.users WHERE id=actor AND (role IN ('support','admin') OR (id=p_owner_id AND customer_type='business'))
 ) THEN RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
 IF p_start IS NULL OR p_end IS NULL OR p_end<=p_start OR p_end-p_start>interval '366 days' OR p_offset<0 OR p_offset>100000 THEN
  RAISE EXCEPTION 'BUSINESS_RANGE_INVALID' USING ERRCODE='22023'; END IF;
 IF p_kind='orders' THEN
  SELECT COALESCE(jsonb_agg(row),'[]'::jsonb) INTO result FROM (
   SELECT to_jsonb(o)||jsonb_build_object('creator_name',u.full_name) row
   FROM public.orders o JOIN public.users u ON u.id=o.created_by_user_id
   WHERE o.business_owner_id=p_owner_id AND o.created_at>=p_start AND o.created_at<p_end
    AND (p_actor_id IS NULL OR o.created_by_user_id=p_actor_id)
   ORDER BY o.created_at DESC,o.id DESC LIMIT 51 OFFSET p_offset
  ) q;
 ELSIF p_kind='transactions' THEN
  SELECT COALESCE(jsonb_agg(row),'[]'::jsonb) INTO result FROM (
   SELECT to_jsonb(t)||jsonb_build_object('tracking_code',o.tracking_code,'creator_name',u.full_name) row
   FROM public.customer_wallet_transactions t LEFT JOIN public.orders o ON o.id=t.order_id
    LEFT JOIN public.users u ON u.id=o.created_by_user_id
   WHERE t.customer_id=p_owner_id AND t.metadata->>'business_owner_id'=p_owner_id::text
    AND t.created_at>=p_start AND t.created_at<p_end
    AND (p_actor_id IS NULL OR t.metadata->>'created_by_user_id'=p_actor_id::text)
   ORDER BY t.created_at DESC,t.id DESC LIMIT 51 OFFSET p_offset
  ) q;
 ELSIF p_kind='audit' THEN
  SELECT COALESCE(jsonb_agg(row),'[]'::jsonb) INTO result FROM (
   SELECT to_jsonb(a) row FROM public.business_audit_events a WHERE a.owner_id=p_owner_id
    AND a.created_at>=p_start AND a.created_at<p_end AND (p_actor_id IS NULL OR a.actor_id=p_actor_id)
   ORDER BY a.created_at DESC,a.id DESC LIMIT 51 OFFSET p_offset
  ) q;
 ELSE RAISE EXCEPTION 'BUSINESS_ACTIVITY_INVALID'; END IF;
 RETURN jsonb_build_object('rows',result,'has_more',jsonb_array_length(result)>50);
END; $fn$;
CREATE FUNCTION public.get_business_activity(p_owner_id uuid,p_kind text,p_start timestamptz,p_end timestamptz,p_actor_id uuid DEFAULT NULL,p_offset integer DEFAULT 0) RETURNS jsonb
LANGUAGE sql SECURITY INVOKER SET search_path='' AS $fn$
 SELECT private.get_business_activity(p_owner_id,p_kind,p_start,p_end,p_actor_id,p_offset);
$fn$;
REVOKE ALL ON FUNCTION private.get_business_activity(uuid,text,timestamptz,timestamptz,uuid,integer),public.get_business_activity(uuid,text,timestamptz,timestamptz,uuid,integer) FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION private.get_business_activity(uuid,text,timestamptz,timestamptz,uuid,integer),public.get_business_activity(uuid,text,timestamptz,timestamptz,uuid,integer) TO authenticated;

CREATE FUNCTION private.business_order_owner(p_order_id uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $fn$
 SELECT private.account_enabled(auth.uid()) AND EXISTS(SELECT 1 FROM public.orders WHERE id=p_order_id AND business_owner_id=auth.uid());
$fn$;
REVOKE ALL ON FUNCTION private.business_order_owner(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION private.business_order_owner(uuid) TO authenticated;
CREATE POLICY orders_business_owner_select ON public.orders FOR SELECT TO authenticated USING(business_owner_id=(SELECT auth.uid()));
CREATE POLICY order_items_business_owner_select ON public.order_items FOR SELECT TO authenticated USING(private.business_order_owner(order_id));
CREATE POLICY order_logs_business_owner_select ON public.order_status_logs FOR SELECT TO authenticated USING(private.business_order_owner(order_id));
CREATE POLICY order_proofs_business_owner_select ON public.order_delivery_proofs FOR SELECT TO authenticated USING(private.business_order_owner(order_id));
CREATE POLICY order_returns_business_owner_select ON public.order_returns FOR SELECT TO authenticated USING(private.business_order_owner(order_id));
