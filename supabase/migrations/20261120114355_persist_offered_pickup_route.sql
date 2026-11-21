-- Persist the exact validated approach quote used to issue each driver offer.
ALTER TABLE public.orders ADD COLUMN offered_pickup_route jsonb;
COMMENT ON COLUMN public.orders.offered_pickup_route IS
  'Server-owned OSRM approach quote for the current offered driver; cleared with the offer.';
ALTER TABLE public.orders ADD CONSTRAINT orders_offered_pickup_route_object
  CHECK (offered_pickup_route IS NULL OR coalesce(
    jsonb_typeof(offered_pickup_route)='object'
    AND jsonb_typeof(offered_pickup_route->'distance_meters')='number'
    AND (offered_pickup_route->>'distance_meters')::numeric>=0,false));

CREATE OR REPLACE FUNCTION private.guard_offered_pickup_route()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $fn$
BEGIN
  IF TG_OP='INSERT' THEN
    IF current_user IN ('anon','authenticated') AND NEW.offered_pickup_route IS NOT NULL THEN
      RAISE EXCEPTION 'OFFER_PICKUP_ROUTE_SERVER_OWNED' USING ERRCODE='42501';
    END IF;
  ELSE
    IF current_user IN ('anon','authenticated')
      AND NEW.offered_pickup_route IS DISTINCT FROM OLD.offered_pickup_route THEN
      RAISE EXCEPTION 'OFFER_PICKUP_ROUTE_SERVER_OWNED' USING ERRCODE='42501';
    END IF;
    IF (NEW.offered_driver_id,NEW.pickup_lat,NEW.pickup_lng) IS DISTINCT FROM
       (OLD.offered_driver_id,OLD.pickup_lat,OLD.pickup_lng)
       AND NEW.offered_pickup_route IS NOT DISTINCT FROM OLD.offered_pickup_route THEN
      NEW.offered_pickup_route:=NULL;
    END IF;
  END IF;
  IF NEW.offered_driver_id IS NULL OR NEW.driver_id IS NOT NULL
    OR NEW.status NOT IN ('pending','confirmed') OR NEW.assignment_timed_out_at IS NOT NULL THEN
    NEW.offered_pickup_route:=NULL;
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION private.guard_offered_pickup_route() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER orders_05_guard_offered_pickup_route BEFORE INSERT OR UPDATE ON public.orders
FOR EACH ROW EXECUTE FUNCTION private.guard_offered_pickup_route();

CREATE OR REPLACE FUNCTION public.commit_road_driver_offer(p_order_id uuid, p_candidates jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_order public.orders%ROWTYPE; v_driver public.drivers%ROWTYPE; v_quote jsonb;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND OR v_order.offered_driver_id IS NOT NULL OR NOT EXISTS
    (SELECT 1 FROM private.road_driver_candidates(p_order_id)) THEN RETURN NULL; END IF;
  IF jsonb_typeof(p_candidates) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'INVALID_ROAD_QUOTES'; END IF;
  -- Rating comes from the driver profile, never from submitted quote JSON.
  FOR v_quote IN
    SELECT q FROM jsonb_array_elements(p_candidates) q
    JOIN public.drivers AS ranked_driver
      ON ranked_driver.user_id = (q->>'user_id')::uuid
    ORDER BY (ranked_driver.dispatch_mode='destination') DESC, (q->>'distance_meters')::double precision ASC,
      COALESCE(ranked_driver.rating, 0) DESC,
      (q->>'duration_seconds')::double precision ASC, q->>'user_id' ASC
  LOOP
    PERFORM pg_advisory_xact_lock(hashtextextended('driver-assignment:' || (v_quote->>'user_id'),0));
    IF NOT private.driver_account_access_gate((v_quote->>'user_id')::uuid) THEN CONTINUE; END IF;
    SELECT d.* INTO v_driver FROM public.drivers d
      JOIN private.road_driver_candidates(p_order_id) c ON c.user_id = d.user_id
      WHERE d.user_id = (v_quote->>'user_id')::uuid FOR UPDATE OF d;
    IF NOT FOUND OR v_driver.is_available IS DISTINCT FROM true
      OR v_driver.approval_status <> 'approved'
      OR v_driver.acceptance_locked_until > clock_timestamp()
      OR v_driver.location_updated_at < clock_timestamp() - interval '3 minutes'
      OR NOT private.valid_pickup_road_quote(v_quote,v_driver,v_order,0,private.driver_dispatch_pickup_limit(v_driver,v_order)) OR NOT private.driver_destination_quote_matches(v_quote,v_driver,v_order)
      OR NOT private.driver_delivery_limit_quote_matches(v_quote,v_driver,v_order) THEN CONTINUE; END IF;
    BEGIN
      UPDATE public.orders SET offered_driver_id = v_driver.user_id,
        offer_expires_at = LEAST(clock_timestamp() + make_interval(secs=>private.business_number(v_order.business_policy,'offer_seconds')::double precision),assignment_expires_at),
        offered_pickup_route = jsonb_build_object(
          'driver_id',v_driver.user_id,'distance_meters',v_quote->'distance_meters',
          'duration_seconds',v_quote->'duration_seconds','quoted_at',v_quote->'quoted_at',
          'origin_lat',v_quote->'origin_lat','origin_lng',v_quote->'origin_lng',
          'pickup_lat',v_quote->'pickup_lat','pickup_lng',v_quote->'pickup_lng'),
        status_note = NULL WHERE id = p_order_id AND driver_id IS NULL AND offered_driver_id IS NULL
        AND assignment_timed_out_at IS NULL AND assignment_expires_at > clock_timestamp()
        AND status IN ('pending','confirmed');
      IF FOUND THEN
        INSERT INTO public.notifications(user_id,title,body,type,is_read,order_id)
          VALUES(v_driver.user_id,'Đơn giao hàng mới',
            format('Đơn %s đang chờ bạn nhận. Điểm lấy: %s',v_order.tracking_code,v_order.pickup_address),
            'order_update',false,p_order_id);
        INSERT INTO public.order_status_logs(order_id,status,title,description,logged_by)
          VALUES(p_order_id,v_order.status,'Đã gửi lời mời tài xế',
            format('Lời mời %s giây; khoảng cách theo tuyến đường OSRM: %s m.',
              private.business_number(v_order.business_policy,'offer_seconds'),
              round((v_quote->>'distance_meters')::numeric)),NULL);
        RETURN v_driver.user_id;
      END IF;
    EXCEPTION WHEN unique_violation THEN CONTINUE;
    END;
  END LOOP;
  RETURN NULL;
END;
$function$;
