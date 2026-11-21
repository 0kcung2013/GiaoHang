-- Targeted work, FIFO snapshots and nearest-free assignment use real RPCs.
-- All fixtures, notifications and wallet changes roll back.
BEGIN;
SET LOCAL statement_timeout = '25s';
SELECT set_config('giaohang.road_dispatch_requested','yes',true);
DO $test$
DECLARE
  v_customer uuid; v_drivers uuid[]; v_order uuid; v_ids uuid[] := '{}';
  v_secret text; v_batch jsonb; v_first jsonb; v_second jsonb;
  v_quotes jsonb; v_selected uuid; v_rejected boolean := false;
BEGIN
  SELECT decrypted_secret INTO v_secret FROM vault.decrypted_secrets WHERE name='road_dispatch_secret';
  BEGIN
    PERFORM public.road_dispatch_batch('invalid-secret',NULL);
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='AUTH_REQUIRED' THEN v_rejected:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'Invalid dispatch authentication accepted'; END IF;
  IF has_function_privilege('authenticated','public.road_dispatch_batch(text,uuid)','execute')
     OR has_function_privilege('anon','public.road_dispatch_batch(text,uuid)','execute')
     OR has_function_privilege('authenticated','private.request_road_dispatch(uuid)','execute') THEN
    RAISE EXCEPTION 'Dispatch became client-accessible';
  END IF;

  SELECT id INTO v_customer FROM public.users WHERE role='customer' LIMIT 1;
  SELECT array_agg(user_id ORDER BY user_id) INTO v_drivers FROM (
    SELECT d.user_id FROM public.drivers d JOIN auth.users a ON a.id=d.user_id
    WHERE (a.banned_until IS NULL OR a.banned_until<=now())
      AND NOT EXISTS (SELECT 1 FROM public.orders o WHERE o.driver_id=d.user_id
        AND o.status IN ('assigned','picking_up','delivering','return_approved','returning'))
      AND NOT EXISTS (SELECT 1 FROM public.orders o WHERE o.offered_driver_id=d.user_id
        AND o.driver_id IS NULL AND o.assignment_timed_out_at IS NULL AND o.status IN ('pending','confirmed'))
    ORDER BY d.user_id LIMIT 2
  ) idle;
  IF v_customer IS NULL OR cardinality(v_drivers) IS DISTINCT FROM 2 THEN
    RAISE EXCEPTION 'Customer and two idle driver accounts required';
  END IF;
  UPDATE public.drivers SET is_available=true,approval_status='approved',acceptance_locked_until=NULL,
    current_lat=10.781,current_lng=106.7,location_updated_at=clock_timestamp(),
    dispatch_mode='nearby',operating_area_id=NULL,destination_lat=NULL,destination_lng=NULL,
    destination_label=NULL,destination_expires_at=NULL,nearby_delivery_limit_m=NULL
  WHERE user_id=ANY(v_drivers);
  FOR i IN 1..22 LOOP
    v_order:=gen_random_uuid();
    v_ids:=array_append(v_ids,v_order);
    INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,
      delivery_address,delivery_lat,delivery_lng,tracking_code,created_at)
    VALUES(v_order,v_customer,'pending','Dispatch batch fixture',10.78,106.7,
      'Dispatch batch fixture',10.79,106.71,'DISPATCH-BATCH-'||v_order,
      clock_timestamp()-make_interval(secs=>60-i));
  END LOOP;
  v_batch:=public.road_dispatch_batch(v_secret,v_ids[22]);
  IF jsonb_array_length(v_batch)<>20 OR NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(v_batch) w WHERE w->>'id'=v_ids[22]::text
  ) THEN RAISE EXCEPTION 'Target order lost behind the first 20 waiting orders'; END IF;
  v_first:=v_batch->0;
  v_second:=v_batch->1;
  IF (v_first->>'created_at')::timestamptz>(v_second->>'created_at')::timestamptz THEN
    RAISE EXCEPTION 'Oldest-first processing changed';
  END IF;
  IF (v_first->'candidates') IS DISTINCT FROM public.road_dispatch_candidates((v_first->>'id')::uuid) THEN
    RAISE EXCEPTION 'Batch snapshot changed eligibility or preferences';
  END IF;
  v_quotes:=jsonb_build_array(
    jsonb_build_object('user_id',v_drivers[1],'origin_lat',10.781,'origin_lng',106.7,
      'pickup_lat',10.78,'pickup_lng',106.7,'distance_meters',300,'duration_seconds',60,'quoted_at',clock_timestamp()),
    jsonb_build_object('user_id',v_drivers[2],'origin_lat',10.781,'origin_lng',106.7,
      'pickup_lat',10.78,'pickup_lng',106.7,'distance_meters',500,'duration_seconds',100,'quoted_at',clock_timestamp()));
  v_selected:=public.commit_road_driver_offer((v_first->>'id')::uuid,v_quotes);
  IF v_selected IS DISTINCT FROM v_drivers[1] THEN RAISE EXCEPTION 'First order did not select nearest driver'; END IF;
  ASSERT (SELECT offered_pickup_route->>'distance_meters' FROM public.orders WHERE id=(v_first->>'id')::uuid)='300','Missing committed approach quote';
  ASSERT (SELECT offered_pickup_route->>'driver_id' FROM public.orders WHERE id=(v_first->>'id')::uuid)=v_drivers[1]::text,'Quote bound to wrong driver';
  v_selected:=public.commit_road_driver_offer((v_second->>'id')::uuid,v_quotes);
  IF v_selected IS DISTINCT FROM v_drivers[2] THEN RAISE EXCEPTION 'Next order did not select nearest free driver'; END IF;
  IF public.commit_road_driver_offer((v_first->>'id')::uuid,v_quotes) IS NOT NULL THEN
    RAISE EXCEPTION 'Repeated work replaced a live offer';
  END IF;
  IF EXISTS (SELECT 1 FROM jsonb_array_elements(public.road_dispatch_batch(v_secret,v_ids[22])) w
    WHERE w->>'id'=v_first->>'id') THEN RAISE EXCEPTION 'Already offered order included'; END IF;
  PERFORM set_config('giaohang.road_dispatch_requested','no',true);
  PERFORM private.request_road_dispatch(v_ids[22]);
  IF NOT EXISTS (SELECT 1 FROM net.http_request_queue
    WHERE convert_from(body,'UTF8')::jsonb->>'order_id'=v_ids[22]::text) THEN
    RAISE EXCEPTION 'Target ID missing from the transaction-bound HTTP request';
  END IF;
  PERFORM set_config('giaohang.road_dispatch_requested','yes',true);
  UPDATE public.orders SET offered_driver_id=NULL,offer_expires_at=NULL WHERE id=(v_first->>'id')::uuid;
  ASSERT (SELECT offered_pickup_route IS NULL FROM public.orders WHERE id=(v_first->>'id')::uuid),'Expired offer retained its quote';
  PERFORM set_config('request.jwt.claim.sub',v_customer::text,true);
  PERFORM set_config('role','authenticated',true);
  BEGIN
    UPDATE public.orders SET offered_pickup_route='{"distance_meters":1}'::jsonb WHERE id=(v_first->>'id')::uuid;
    RAISE EXCEPTION 'Client changed server quote';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('role','postgres',true);
  RAISE NOTICE 'PASS targeted dispatch, FIFO, eligibility snapshot, nearest free driver, retries and ACL';
END;
$test$;
ROLLBACK;
