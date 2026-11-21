-- Stable five-row pages; INVOKER retains the existing orders SELECT policies.
CREATE INDEX IF NOT EXISTS orders_customer_page_idx ON public.orders(customer_id,created_at DESC,id DESC);
CREATE FUNCTION public.list_customer_order_page(p_customer_id uuid,p_history boolean DEFAULT false,
  p_query text DEFAULT '',p_status text DEFAULT 'all',p_page integer DEFAULT 0,
  p_from timestamptz DEFAULT NULL,p_until timestamptz DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path='' AS $fn$
DECLARE result jsonb;
BEGIN
  IF auth.uid() IS NULL OR p_customer_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'ORDER_LIST_FORBIDDEN' USING ERRCODE='42501'; END IF;
  IF p_page IS NULL OR p_page<0 OR length(p_query)>200 OR p_history IS NULL
    OR p_status NOT IN ('all','delivered','cancelled','returned') THEN
    RAISE EXCEPTION 'ORDER_LIST_INVALID_FILTER' USING ERRCODE='22023'; END IF;
  WITH filtered AS MATERIALIZED (
    SELECT o.* FROM public.orders o WHERE o.customer_id=p_customer_id
      AND (o.status IN ('delivered','cancelled','returned'))=p_history
      AND (NOT p_history OR p_status='all' OR o.status::text=p_status)
      AND (NOT p_history OR p_from IS NULL OR o.created_at>=p_from)
      AND (NOT p_history OR p_until IS NULL OR o.created_at<p_until)
      AND (coalesce(btrim(p_query),'')='' OR position(lower(btrim(p_query)) IN lower(concat_ws(' ',
        coalesce(nullif(o.tracking_code,''),'#'||left(o.id::text,8)),o.pickup_address,o.delivery_address,o.recipient_name)))>0)
  ), counted AS (
    SELECT count(*)::integer total FROM filtered
  ), bounds AS (
    SELECT total,least(p_page,greatest(0,(total-1)/5)) page FROM counted
  )
  SELECT jsonb_build_object('total',b.total,'page',b.page,'orders',coalesce((
    SELECT jsonb_agg(to_jsonb(rows) ORDER BY rows.created_at DESC,rows.id DESC)
    FROM (SELECT * FROM filtered ORDER BY created_at DESC,id DESC LIMIT 5 OFFSET b.page*5) rows
  ),'[]'::jsonb)) INTO result FROM bounds b;
  RETURN result;
END; $fn$;
REVOKE ALL ON FUNCTION public.list_customer_order_page(uuid,boolean,text,text,integer,timestamptz,timestamptz) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.list_customer_order_page(uuid,boolean,text,text,integer,timestamptz,timestamptz) TO authenticated;
