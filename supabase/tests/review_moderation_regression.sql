-- Synthetic database regression. All changes roll back.
BEGIN;
DO $test$
DECLARE
  customer uuid := gen_random_uuid();
  driver_user uuid := gen_random_uuid();
  outsider uuid := gen_random_uuid();
  support_user uuid := gen_random_uuid();
  driver_profile uuid;
  order_id uuid := gen_random_uuid();
  other_order uuid := gen_random_uuid();
  expired_order uuid := gen_random_uuid();
  review_id uuid := gen_random_uuid();
  reverse_review uuid := gen_random_uuid();
  positive_review uuid := gen_random_uuid();
  expired_review uuid := gen_random_uuid();
  proof_id uuid := gen_random_uuid();
  unrelated_proof uuid := gen_random_uuid();
  driver_ticket uuid;
  customer_ticket uuid;
  fixture record;
  response jsonb;
BEGIN
  IF has_table_privilege('authenticated','private.review_cases','SELECT')
    OR has_function_privilege('anon','public.get_support_review_case(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'Moderation data is exposed directly';
  END IF;
  INSERT INTO public.users(id,email,full_name,role) VALUES
    (customer,customer||'@review-test.invalid','Customer fixture','customer'),
    (driver_user,driver_user||'@review-test.invalid','Driver fixture','driver'),
    (outsider,outsider||'@review-test.invalid','Other driver fixture','driver'),
    (support_user,support_user||'@review-test.invalid','Support fixture','support');
  INSERT INTO public.drivers(user_id,is_available,approval_status) VALUES (driver_user,false,'approved') RETURNING id INTO driver_profile;
  -- Pickup proofs require a live assignment, and a driver has one active order at a time.
  FOR fixture IN SELECT * FROM (VALUES
    (order_id,proof_id,clock_timestamp()),
    (other_order,unrelated_proof,clock_timestamp()),
    (expired_order,gen_random_uuid(),clock_timestamp()-interval '15 days')
  ) AS orders(id,pickup_proof_id,delivered_at)
  LOOP
    INSERT INTO public.orders(id,customer_id,driver_id,status,pickup_address,pickup_lat,pickup_lng,
      delivery_address,delivery_lat,delivery_lng,tracking_code,goods_value)
    VALUES (fixture.id,customer,driver_user,'picking_up','Test pickup',11,106,
      'Test delivery',11.01,106.01,'GH-DEMO-REVIEW-'||fixture.id,150000);
    INSERT INTO public.order_delivery_proofs(id,order_id,driver_id,stage,storage_path,captured_at,captured_lat,captured_lng)
    VALUES (fixture.pickup_proof_id,fixture.id,driver_user,'pickup',
      driver_user||'/'||fixture.id||'/pickup.webp',fixture.delivered_at,11,106);
    UPDATE public.orders SET status='delivered',
      actual_picked_up_at=fixture.delivered_at,
      actual_delivered_at=fixture.delivered_at,
      pickup_handoff=jsonb_build_object('confirmed_at',fixture.delivered_at,
        'driver_id',driver_user,'customer_id',customer)
    WHERE id=fixture.id;
  END LOOP;
  INSERT INTO public.driver_wallet_transactions(driver_id,transaction_type,amount,available_delta,idempotency_key)
  VALUES (driver_user,'cod_settlement',50000,50000,'review-topup:'||driver_user);
  INSERT INTO public.reviews(id,order_id,reviewer_id,reviewee_id,driver_id,direction,rating)
  VALUES (review_id,order_id,customer,driver_user,driver_profile,'customer_to_driver',3),
    (reverse_review,order_id,driver_user,customer,driver_profile,'driver_to_customer',2),
    (positive_review,other_order,customer,driver_user,driver_profile,'customer_to_driver',4),
    (expired_review,expired_order,customer,driver_user,driver_profile,'customer_to_driver',1);

  PERFORM set_config('request.jwt.claim.sub',outsider::text,true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.list_support_review_cases();
    RAISE EXCEPTION 'Driver read the staff review queue';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM public.get_support_review_case(review_id);
    RAISE EXCEPTION 'Driver read private staff review';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  IF (public.list_my_review_violations(review_id)->>'total')::int<>0 THEN RAISE EXCEPTION 'Other driver can see the case'; END IF;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub',support_user::text,true);
  SET LOCAL ROLE authenticated;
  response:=public.list_support_review_cases(
    p_scope=>'active',p_query=>order_id::text,p_direction=>NULL,p_state=>NULL,
    p_category=>NULL,p_outcome=>NULL,p_rating=>NULL,p_offset=>0,p_newest=>false);
  IF (response->>'total')::int IS DISTINCT FROM 2
    OR (response->'scopes'->>'active')::int IS DISTINCT FROM 2
    OR jsonb_array_length(response->'items') IS DISTINCT FROM 2
    OR public.get_support_review_case(positive_review) IS NOT NULL THEN
    RAISE EXCEPTION 'Expected 2 cases including 3 stars; excluded 4 stars';
  END IF;
  PERFORM public.update_support_review_case(review_id,0,'claim');
  PERFORM public.update_support_review_case(review_id,1,'conversation',p_value=>'customer');
  customer_ticket:=(public.get_support_review_case(review_id)->>'customer_ticket_id')::uuid;
  BEGIN
    PERFORM public.update_support_review_case(review_id,2,'conclude','Verified loss','confirmed','missing_goods',2,150000,49000,0);
    RAISE EXCEPTION 'Stale wallet was charged';
  EXCEPTION WHEN serialization_failure THEN NULL;
  END;
  PERFORM public.update_support_review_case(review_id,2,'conclude','Verified loss','confirmed','missing_goods',2,150000,50000,0);
  BEGIN
    PERFORM public.update_support_review_case(review_id,2,'conclude','Duplicate','confirmed','missing_goods',2,150000,50000,0);
    RAISE EXCEPTION 'Stale staff decision was applied';
  EXCEPTION WHEN serialization_failure THEN NULL;
  END;
  RESET ROLE;
  IF (SELECT coalesce(sum(available_delta),0) FROM public.driver_wallet_transactions WHERE driver_id=driver_user)<>-100000 THEN
    RAISE EXCEPTION 'Expected a single 150000 charge against 50000';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',driver_user::text,true);
  SET LOCAL ROLE authenticated;
  IF (public.list_my_review_violations()->>'active_points')::int<>2 THEN RAISE EXCEPTION 'Confirmed points missing'; END IF;
  BEGIN
    PERFORM public.submit_review_appeal(review_id,'Wrong order evidence',ARRAY[unrelated_proof]);
    RAISE EXCEPTION 'Appeal accepted unrelated proof';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  PERFORM public.submit_review_appeal(review_id,'Check pickup evidence',ARRAY[proof_id]);
  PERFORM public.submit_review_appeal(review_id,'Retry',ARRAY[proof_id]);
  driver_ticket:=(public.list_my_review_violations(review_id)->'items'->0->>'driver_ticket_id')::uuid;
  IF driver_ticket IS NULL OR driver_ticket=customer_ticket THEN RAISE EXCEPTION 'Appeal requires a separate driver conversation'; END IF;
  RESET ROLE;

  PERFORM set_config('request.jwt.claim.sub',support_user::text,true);
  SET LOCAL ROLE authenticated;
  response:=public.get_support_review_case(review_id);
  IF response->>'appeal_reason'<>'Check pickup evidence' OR response->'appeal_stages'<> '["pickup"]'::jsonb THEN
    RAISE EXCEPTION 'Original appeal or selected proof was lost';
  END IF;
  PERFORM public.update_support_review_case(review_id,4,'resolve_appeal','Decision overturned','revoked');
  RESET ROLE;
  IF (SELECT sum(available_delta) FROM public.driver_wallet_transactions WHERE driver_id=driver_user)<>50000
    OR (SELECT count(*) FROM public.notifications WHERE user_id=driver_user AND review_case_id=review_id)<>2 THEN
    RAISE EXCEPTION 'Expected one reversal and the two driver notifications';
  END IF;
  PERFORM set_config('request.jwt.claim.sub',driver_user::text,true);
  SET LOCAL ROLE authenticated;
  response:=public.list_my_review_violations(review_id);
  IF (response->>'active_points')::int<>0 OR response->'items'->0->>'appeal_state'<>'revoked'
    OR response->'items'->0->>'payout_status'<>'reversed' THEN RAISE EXCEPTION 'Expected revoked decision and wallet adjustment'; END IF;
  RESET ROLE;

  -- A prior order-specific credit reduces the charge. Delayed verification
  -- cannot start a new 14-day window, even when a wallet decision is needed.
  INSERT INTO public.customer_wallet_transactions(customer_id,order_id,transaction_type,
    amount,available_delta,idempotency_key)
  VALUES(customer,expired_order,'risk_credit',80000,80000,'review-test-risk:'||expired_order);
  PERFORM set_config('request.jwt.claim.sub',support_user::text,true);
  SET LOCAL ROLE authenticated;
  PERFORM public.update_support_review_case(expired_review,0,'claim');
  PERFORM public.update_support_review_case(expired_review,1,'conclude','Verified partial settlement',
    'confirmed','missing_goods',2,150000,50000,80000);
  RESET ROLE;
  IF (SELECT amount FROM public.driver_wallet_transactions tx WHERE tx.order_id=expired_order
    AND tx.transaction_type='review_goods_charge') IS DISTINCT FROM 70000::bigint THEN
    RAISE EXCEPTION 'Prior reimbursement must reduce charge';
  END IF;
  PERFORM set_config('request.jwt.claim.sub',driver_user::text,true);
  SET LOCAL ROLE authenticated;
  response:=public.list_my_review_violations(expired_review);
  IF (response->>'active_points')::int<>0 OR (response->'items'->0->>'can_appeal')::boolean IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Expired points must stay expired and the decision must remain appealable';
  END IF;
  PERFORM public.submit_review_appeal(expired_review,'Please recheck the original evidence','{}');
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub',support_user::text,true);
  SET LOCAL ROLE authenticated;
  PERFORM public.update_support_review_case(expired_review,3,'resolve_appeal','Original evidence still applies','upheld');
  RESET ROLE;
  IF (SELECT sum(available_delta) FROM public.driver_wallet_transactions WHERE driver_id=driver_user)<>-20000
    OR NOT EXISTS(SELECT 1 FROM public.notifications WHERE user_id=driver_user AND review_case_id=expired_review
      AND title='Giữ nguyên vi phạm') THEN
    RAISE EXCEPTION 'An upheld appeal must retain the charge and notify the driver';
  END IF;
  RAISE NOTICE 'Review queue, wallet charge/reversal, proof ownership and appeal notifications passed';
END;
$test$;
ROLLBACK;
