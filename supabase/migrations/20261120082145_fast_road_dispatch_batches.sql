-- Dispatch ready orders using a targeted wake-up and one candidate snapshot.
-- Application eligibility/offer validation remains in existing RPCs.
CREATE OR REPLACE FUNCTION public.road_dispatch_batch(p_secret text, p_order_id uuid DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $fn$
DECLARE v_secret text; v_work jsonb;
BEGIN
  SELECT decrypted_secret INTO v_secret FROM vault.decrypted_secrets WHERE name='road_dispatch_secret';
  IF p_secret IS NULL OR v_secret IS NULL OR p_secret<>v_secret THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  WITH selected_ids AS (
    (SELECT o.id FROM public.orders o
     WHERE o.driver_id IS NULL AND o.status IN ('pending','confirmed')
       AND o.assignment_timed_out_at IS NULL AND o.assignment_expires_at>now()
       AND o.payment_status IN ('paid','not_required')
       AND coalesce(o.note,'')<>'FREEPICK_DEMO_PERSISTENT' AND o.offered_driver_id IS NULL
       -- Orders without an eligible driver must not occupy every retry slot.
       AND EXISTS (SELECT 1 FROM private.road_driver_candidates(o.id))
     ORDER BY o.created_at,o.id LIMIT 20)
    UNION
    SELECT p_order_id WHERE p_order_id IS NOT NULL
  ), waiting AS (
    SELECT o.id,o.pickup_lat,o.pickup_lng,o.delivery_lat,o.delivery_lng,o.created_at,o.business_policy
    FROM public.orders o JOIN selected_ids s ON s.id=o.id
    WHERE o.driver_id IS NULL AND o.status IN ('pending','confirmed')
      AND o.assignment_timed_out_at IS NULL AND o.assignment_expires_at>now()
      AND o.payment_status IN ('paid','not_required')
      AND coalesce(o.note,'')<>'FREEPICK_DEMO_PERSISTENT' AND o.offered_driver_id IS NULL
    ORDER BY (o.id IS NOT DISTINCT FROM p_order_id) DESC,o.created_at,o.id LIMIT 20
  )
  SELECT coalesce(jsonb_agg(to_jsonb(w) || jsonb_build_object('candidates',
    public.road_dispatch_candidates(w.id)) ORDER BY w.created_at,w.id),'[]'::jsonb)
  INTO v_work FROM waiting w;
  RETURN v_work;
END;
$fn$;
REVOKE ALL ON FUNCTION public.road_dispatch_batch(text,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.road_dispatch_batch(text,uuid) TO service_role;

CREATE OR REPLACE FUNCTION private.request_road_dispatch(p_order_id uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $fn$
DECLARE v_secret text; v_url text;
BEGIN
  IF current_setting('giaohang.road_dispatch_requested',true)='yes' THEN RETURN; END IF;
  SELECT decrypted_secret INTO v_secret FROM vault.decrypted_secrets WHERE name='road_dispatch_secret';
  SELECT decrypted_secret INTO v_url FROM vault.decrypted_secrets WHERE name='road_dispatch_url';
  IF v_secret IS NULL OR v_url IS NULL THEN RAISE EXCEPTION 'ROAD_DISPATCH_NOT_CONFIGURED'; END IF;
  PERFORM net.http_post(url:=v_url,body:=jsonb_build_object('order_id',p_order_id),
    headers:=jsonb_build_object('Content-Type','application/json','x-road-dispatch-secret',v_secret),
    timeout_milliseconds:=30000);
  PERFORM set_config('giaohang.road_dispatch_requested','yes',true);
END;
$fn$;
REVOKE ALL ON FUNCTION private.request_road_dispatch(uuid) FROM PUBLIC,anon,authenticated;

-- Preserve no-argument callers used by recovery/cron entry points.
CREATE OR REPLACE FUNCTION private.request_road_dispatch()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $fn$
BEGIN
  PERFORM private.request_road_dispatch(NULL::uuid);
END;
$fn$;

CREATE OR REPLACE FUNCTION private.dispatch_next_order_offer_unbounded(p_order_id uuid, p_radius_meters double precision DEFAULT 2000)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  offer_order public.orders%ROWTYPE;
  candidate record;
  v_now timestamptz := clock_timestamp();
  excluded_drivers jsonb;
  offer_deadline timestamptz;
BEGIN
  SELECT *
  INTO offer_order
  FROM public.orders
  WHERE id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN RETURN NULL; END IF;

  IF COALESCE(offer_order.note, '') = 'FREEPICK_DEMO_PERSISTENT' THEN
    UPDATE public.orders
    SET offered_driver_id = NULL,
        offer_expires_at = NULL,
        status_note = NULL
    WHERE id = p_order_id;
    RETURN NULL;
  END IF;

  IF offer_order.driver_id IS NOT NULL
     OR offer_order.status NOT IN (
       'pending'::public.order_status,
       'confirmed'::public.order_status
     )
     OR offer_order.assignment_timed_out_at IS NOT NULL THEN
    RETURN NULL;
  END IF;

  excluded_drivers := COALESCE(offer_order.rejected_by, '[]'::jsonb);

  IF offer_order.assignment_expires_at <= v_now THEN
    IF offer_order.offered_driver_id IS NOT NULL
       AND NOT (excluded_drivers ? offer_order.offered_driver_id::text) THEN
      excluded_drivers := excluded_drivers
        || pg_catalog.jsonb_build_array(offer_order.offered_driver_id::text);
    END IF;
    UPDATE public.orders
    SET assignment_timed_out_at = v_now,
        offered_driver_id = NULL,
        offer_expires_at = NULL,
        rejected_by = excluded_drivers,
        status_note = format('Không có tài xế nhận đơn trong vòng %s phút.',private.business_number(offer_order.business_policy,'assignment_minutes'))
    WHERE id = p_order_id AND assignment_timed_out_at IS NULL;
    IF FOUND THEN
      INSERT INTO public.order_status_logs(
        order_id, status, title, description, logged_by
      ) VALUES (
        p_order_id, offer_order.status, 'Chưa tìm thấy tài xế',
        format('Không có tài xế nhận đơn trong vòng %s phút.',private.business_number(offer_order.business_policy,'assignment_minutes')), NULL
      );
    END IF;
    RETURN NULL;
  END IF;

  IF offer_order.offered_driver_id IS NOT NULL
     AND offer_order.offer_expires_at > v_now THEN
    RETURN offer_order.offered_driver_id;
  END IF;

  IF offer_order.offered_driver_id IS NOT NULL THEN
    IF NOT (excluded_drivers ? offer_order.offered_driver_id::text) THEN
      excluded_drivers := excluded_drivers
        || pg_catalog.jsonb_build_array(offer_order.offered_driver_id::text);
    END IF;
    INSERT INTO public.order_status_logs(
      order_id, status, title, description, logged_by
    ) VALUES (
      p_order_id, offer_order.status, 'Lời mời tài xế hết hạn',
      format('Tài xế không phản hồi lời mời trong vòng %s giây.',private.business_number(offer_order.business_policy,'offer_seconds')), NULL
    );
    UPDATE public.orders
    SET rejected_by = excluded_drivers,
        offered_driver_id = NULL,
        offer_expires_at = NULL
    WHERE id = p_order_id;
  END IF;

  IF offer_order.payment_status IN ('paid','not_required') THEN
    PERFORM private.request_road_dispatch(p_order_id);
  END IF;
  RETURN NULL;
END;
$function$;
