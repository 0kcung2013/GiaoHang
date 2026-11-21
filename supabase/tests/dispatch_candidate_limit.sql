-- Synthetic identities, settings revisions and orders are rolled back together.
BEGIN;
SET LOCAL statement_timeout='25s';
SELECT set_config('giaohang.road_dispatch_requested','yes',true);
DO $test$
DECLARE
  v_admin uuid:=gen_random_uuid(); v_customer uuid:=gen_random_uuid(); v_driver uuid;
  v_ids uuid[]:='{}'; v_order uuid:=gen_random_uuid(); v_new_order uuid:=gen_random_uuid();
  v_settings jsonb; v_saved jsonb; v_candidates jsonb; v_bad numeric;
BEGIN
  INSERT INTO auth.users(id,email,email_confirmed_at)
  VALUES(v_admin,v_admin||'@dispatch-cap.invalid',clock_timestamp()),
    (v_customer,v_customer||'@dispatch-cap.invalid',clock_timestamp());
  UPDATE public.users SET role='admin' WHERE id=v_admin;
  FOR i IN 1..25 LOOP
    v_driver:=gen_random_uuid(); v_ids:=array_append(v_ids,v_driver);
    INSERT INTO auth.users(id,email,email_confirmed_at)
      VALUES(v_driver,v_driver||'@dispatch-cap.invalid',clock_timestamp());
    UPDATE public.users SET role='driver' WHERE id=v_driver;
    INSERT INTO public.drivers(user_id,is_available,approval_status,current_lat,current_lng,location_updated_at)
      VALUES(v_driver,true,'approved',80+i*0.0001,160,clock_timestamp())
      ON CONFLICT(user_id) DO UPDATE SET is_available=true,approval_status='approved',
        current_lat=excluded.current_lat,current_lng=excluded.current_lng,location_updated_at=excluded.location_updated_at;
  END LOOP;
  v_settings:=private.current_business_settings();
  PERFORM set_config('request.jwt.claim.sub',v_admin::text,true);
  v_saved:=public.update_business_settings((v_settings->'values')||'{"dispatch_candidate_limit":20}'::jsonb,
    (v_settings->>'revision')::bigint,'Test default 20 candidates');
  INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code)
  VALUES(v_order,v_customer,'pending','Dispatch cap fixture',80,160,
    'Dispatch cap fixture',80.001,160,'DISPATCH-CAP-'||v_order);
  v_candidates:=public.road_dispatch_candidates(v_order);
  ASSERT jsonb_array_length(v_candidates)=20,'Default candidate cap not applied';
  ASSERT v_candidates->0->>'user_id'=v_ids[1]::text,'Nearest straight-line candidate missing';
  ASSERT v_candidates->19->>'user_id'=v_ids[20]::text,'Cap selected wrong 20 candidates';
  ASSERT private.business_number('{"values":{}}'::jsonb,'dispatch_candidate_limit')=20,'Legacy snapshot default missing';

  PERFORM set_config('request.jwt.claim.sub',v_customer::text,true);
  BEGIN
    PERFORM public.update_business_settings((v_saved->'values')||'{"dispatch_candidate_limit":10}'::jsonb,
      (v_saved->>'revision')::bigint,'Customer tries changing cap');
    RAISE EXCEPTION 'Customer changed the candidate limit';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('request.jwt.claim.sub',v_admin::text,true);
  v_saved:=public.update_business_settings((v_saved->'values')||'{"dispatch_candidate_limit":10}'::jsonb,
    (v_saved->>'revision')::bigint,'Admin changes candidate cap to 10');
  INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code)
  VALUES(v_new_order,v_customer,'pending','Dispatch cap fixture',80,160,
    'Dispatch cap fixture',80.001,160,'DISPATCH-CAP-'||v_new_order);
  ASSERT jsonb_array_length(public.road_dispatch_candidates(v_new_order))=10,'New Admin limit ignored';
  ASSERT jsonb_array_length(public.road_dispatch_candidates(v_order))=20,'Existing order snapshot changed';
  ASSERT EXISTS(SELECT 1 FROM public.system_settings
    WHERE key='business_settings_revision:'||(v_saved->>'revision')
      AND value->'previous_values'->>'dispatch_candidate_limit'='20'),'Missing audit revision';

  v_saved:=public.update_business_settings((v_saved->'values')-'dispatch_candidate_limit',
    (v_saved->>'revision')::bigint,'Older Admin client saves settings');
  ASSERT v_saved->'values'->>'dispatch_candidate_limit'='10','Older client reset the candidate limit';
  FOREACH v_bad IN ARRAY ARRAY[0::numeric,101::numeric,1.5::numeric] LOOP
    BEGIN
      PERFORM private.validate_business_settings((v_saved->'values')||jsonb_build_object('dispatch_candidate_limit',v_bad));
      RAISE EXCEPTION 'Invalid candidate limit accepted';
    EXCEPTION WHEN SQLSTATE '22023' THEN NULL;
    END;
  END LOOP;
END;
$test$;
ROLLBACK;
