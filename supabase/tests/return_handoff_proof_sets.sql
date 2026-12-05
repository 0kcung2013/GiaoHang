-- Run after return_handoff_proof_sets. Synthetic rows and ledger writes roll back.
BEGIN;
SET LOCAL lock_timeout = '5s';
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);
DO $test$
DECLARE
  customer_id uuid := gen_random_uuid();
  driver_id uuid := gen_random_uuid();
  support_id uuid := gen_random_uuid();
  test_order uuid := gen_random_uuid();
  report_id uuid := gen_random_uuid();
  dispute_id uuid;
  mission public.order_returns%ROWTYPE;
  photos jsonb;
  signature_path text;
  expected_delivery_earning bigint;
BEGIN
  INSERT INTO public.users(id,email,full_name,role) VALUES
    (customer_id,customer_id||'@return-proof.example.invalid','Return proof customer','customer'),
    (driver_id,driver_id||'@return-proof.example.invalid','Return proof driver','driver'),
    (support_id,support_id||'@return-proof.example.invalid','Return proof support','support');
  PERFORM set_config('request.jwt.claim.sub',customer_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',customer_id,'role','authenticated')::text,true);
  INSERT INTO public.orders(id,customer_id,driver_id,status,
    pickup_address,pickup_lat,pickup_lng,delivery_address,delivery_lat,delivery_lng,
    actual_picked_up_at,tracking_code,delivery_fee,driver_net_earning,total_price)
  VALUES(test_order,customer_id,driver_id,'delivering',
    'Return proof test pickup',10.775,106.68,'Return proof test delivery',10.785,106.69,
    clock_timestamp()-interval '1 hour','TEST-RETURN-PROOF-'||test_order,30000,20000,30000);
  SELECT round(COALESCE(driver_net_earning,delivery_fee,0))::bigint
    INTO expected_delivery_earning FROM public.orders WHERE id=test_order;
  PERFORM set_config('request.jwt.claim.sub',driver_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',driver_id,'role','authenticated')::text,true);
  INSERT INTO public.order_status_logs(order_id,status,title,description,logged_by,created_at)
  VALUES(test_order,'delivering','Tài xế đã đến điểm giao','Synthetic arrival',driver_id,clock_timestamp()-interval '11 minutes');
  INSERT INTO public.risk_reports(id,order_id,reported_by,updated_by,reporter_role_snapshot,
    category,title,description)
  VALUES(report_id,test_order,driver_id,driver_id,'driver','contact_issue',
    'Return proof regression','Synthetic return handoff verification, rolled back after test.');
  PERFORM set_config('request.jwt.claim.sub',support_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',support_id,'role','authenticated')::text,true);
  UPDATE public.risk_reports SET assigned_to=support_id,status='investigating',updated_by=support_id WHERE id=report_id;
  SELECT * INTO mission FROM public.support_approve_return(report_id,'recipient_unreachable',
    'sender','Return proof test pickup',10.775,106.68,10.785,106.69,1600,300,
    'osrm','platform',0,15000,NULL);
  PERFORM set_config('request.jwt.claim.sub',driver_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',driver_id,'role','authenticated')::text,true);
  PERFORM public.start_order_return(test_order);

  SELECT jsonb_agg(jsonb_build_object(
    'storage_path',format('r2://media/orders/%s/delivery-proofs/return/photos/%s_%s.jpg',test_order,number,gen_random_uuid()),
    'captured_at',clock_timestamp(),'captured_lat',10.775,'captured_lng',106.68
  ) ORDER BY number) INTO photos FROM generate_series(1,5) number;
  signature_path := format('r2://media/orders/%s/delivery-proofs/return_signature/photos/1_%s.png',test_order,gen_random_uuid());
  ASSERT NOT has_function_privilege('anon','public.confirm_order_return_with_proofs(uuid,text,jsonb,text,text)','execute');

  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub',customer_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',customer_id,'role','authenticated')::text,true);
  BEGIN
    PERFORM public.confirm_order_return_with_proofs(test_order,'Test receiver',photos,signature_path,NULL);
    RAISE EXCEPTION 'Customer completed driver return';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('request.jwt.claim.sub',driver_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',driver_id,'role','authenticated')::text,true);
  BEGIN
    PERFORM public.confirm_order_return_with_proofs(test_order,'Test receiver',photos||jsonb_build_array(photos->0),signature_path,NULL);
    RAISE EXCEPTION 'Six photos accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM<>'INVALID_RETURN_PROOFS' THEN RAISE; END IF;
  END;
  BEGIN
    PERFORM public.confirm_order_return_with_proofs(test_order,'Test receiver',photos,NULL,NULL);
    RAISE EXCEPTION 'Missing signature accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM<>'INVALID_RETURN_PROOFS' THEN RAISE; END IF;
  END;
  BEGIN
    PERFORM public.confirm_order_return_with_proofs(test_order,'Test receiver',jsonb_set(photos,'{4,captured_lat}','11'::jsonb),signature_path,NULL);
    RAISE EXCEPTION 'Out-of-geofence photo accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM<>'RETURN_OUTSIDE_GEOFENCE' THEN RAISE; END IF;
  END;
  ASSERT NOT EXISTS(SELECT 1 FROM public.order_delivery_proofs WHERE order_id=test_order);
  SELECT * INTO mission FROM public.confirm_order_return_with_proofs(test_order,'Test receiver',photos,signature_path,NULL);
  PERFORM public.confirm_order_return_with_proofs(test_order,'Test receiver',photos,signature_path,NULL);
  ASSERT mission.status='returned' AND mission.receiver_name='Test receiver';
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id=test_order)=6;
  BEGIN
    PERFORM public.confirm_order_return_with_proofs(test_order,'Test receiver',photos-0,signature_path,NULL);
    RAISE EXCEPTION 'Completed evidence replaced';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM<>'INVALID_RETURN_COMPLETE_STATE' THEN RAISE; END IF;
  END;

  PERFORM set_config('request.jwt.claim.sub',support_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',support_id,'role','authenticated')::text,true);
  ASSERT (SELECT count(*) FROM public.order_delivery_proofs WHERE order_id=test_order)=6;
  ASSERT (SELECT storage_path FROM public.order_delivery_proofs WHERE order_id=test_order AND stage='return_signature')=signature_path;
  ASSERT (SELECT count(*) FROM public.order_returns WHERE order_id=test_order AND status='returned')=1;
  INSERT INTO public.support_tickets(requester_id,created_by,order_id,subject,message,priority)
  VALUES(customer_id,support_id,test_order,'Tranh chấp hoàn hàng',
    'Synthetic return dispute verification; all rows roll back.','high')
  RETURNING id INTO dispute_id;
  -- Staff-created tickets are already assigned and in progress by the existing trigger.
  ASSERT (SELECT status='in_progress' AND assigned_to=support_id FROM public.support_tickets WHERE id=dispute_id);
  PERFORM public.post_support_ticket_message(dispute_id,'Synthetic internal evidence review','internal');
  PERFORM public.transition_support_ticket(dispute_id,'resolved','Synthetic verification completed from return evidence.');
  ASSERT (SELECT status FROM public.support_tickets WHERE id=dispute_id)='resolved';
  ASSERT (SELECT count(*) FROM public.case_messages WHERE ticket_id=dispute_id
    AND body='Synthetic internal evidence review' AND visibility='internal')=1;
  PERFORM set_config('request.jwt.claim.sub',customer_id::text,true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',customer_id,'role','authenticated')::text,true);
  ASSERT NOT EXISTS(SELECT 1 FROM public.case_messages WHERE ticket_id=dispute_id AND visibility='internal');
  RESET ROLE;
  ASSERT (SELECT count(*) FROM public.driver_wallet_transactions WHERE order_id=test_order AND transaction_type='return_earning')=1;
  ASSERT (SELECT count(*) FROM public.driver_wallet_transactions WHERE order_id=test_order AND transaction_type='return_delivery_earning')=1;
  ASSERT (SELECT sum(available_delta) FROM public.driver_wallet_transactions WHERE order_id=test_order
    AND transaction_type IN ('return_earning','return_delivery_earning'))=expected_delivery_earning+mission.driver_return_earning;
  ASSERT (SELECT count(*) FROM public.risk_report_events WHERE risk_report_id=report_id AND event_type='return_completed')=1;
END;
$test$;
ROLLBACK;
SELECT 'return proof, staff read and dispute workflow checks passed; fixtures rolled back' AS result;
