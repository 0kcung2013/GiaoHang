-- Synthetic identities, wallet and decisions. All writes are rolled back.
BEGIN;
SELECT set_config('giaohang.road_dispatch_requested','yes',true);
DO $test$
DECLARE
  staff uuid:=gen_random_uuid();
  admin_id uuid:=gen_random_uuid();
  driver uuid:=gen_random_uuid();
  customer uuid:=gen_random_uuid();
  delivery uuid:=gen_random_uuid();
  report_id uuid:=gen_random_uuid();
  photo_id uuid:=gen_random_uuid();
  next_order uuid:=gen_random_uuid();
  c public.driver_goods_recoveries%ROWTYPE;
  initial_lock timestamptz;
BEGIN
  INSERT INTO auth.users(id,email,email_confirmed_at)
  SELECT id,id||'@recovery-test.invalid',clock_timestamp() FROM unnest(ARRAY[staff,admin_id,driver,customer]) id;
  UPDATE public.users SET role='support' WHERE id=staff;
  UPDATE public.users SET role='admin' WHERE id=admin_id;
  UPDATE public.users SET role='driver' WHERE id=driver;
  INSERT INTO public.drivers(user_id,is_available,approval_status,current_lat,current_lng,location_updated_at)
  VALUES(driver,true,'approved',80,160,clock_timestamp())
  ON CONFLICT(user_id) DO UPDATE SET is_available=true,approval_status='approved',
    current_lat=80,current_lng=160,location_updated_at=clock_timestamp();
  INSERT INTO public.orders(id,customer_id,driver_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code,goods_value,actual_picked_up_at)
  VALUES(delivery,customer,driver,'delivered','Test',80,160,'Test',80.001,160,'RECOVERY-'||delivery,800000,clock_timestamp());
  INSERT INTO public.order_delivery_proofs(id,order_id,driver_id,stage,storage_path)
  VALUES(photo_id,delivery,driver,'delivery','r2://media/orders/'||delivery||'/delivery-proofs/delivery/photos/test.webp');
  INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code)
  VALUES(next_order,customer,'pending','Test',80,160,'Test',80.001,160,'RECOVERY-'||next_order);
  INSERT INTO public.driver_wallet_transactions(driver_id,transaction_type,amount,available_delta,held_delta,
    provider,provider_txn_ref,idempotency_key,completed_at)
  VALUES(driver,'vnpay_topup',400000,400000,0,'vnpay','recovery:'||driver,'recovery:topup:'||driver,clock_timestamp()),
    (driver,'cod_hold',100000,-100000,100000,NULL,NULL,'recovery:hold:'||driver,clock_timestamp());
  INSERT INTO public.driver_wallet_transactions(driver_id,order_id,transaction_type,amount,available_delta,
    idempotency_key,completed_at)
  VALUES(driver,delivery,'cod_advance_capture',100000,-100000,'recovery:capture:'||delivery,clock_timestamp());

  PERFORM set_config('request.jwt.claim.sub',customer::text,true);
  SET LOCAL ROLE authenticated;
  PERFORM public.create_participant_risk_report(report_id,delivery,'cargo_issue',
    'Khách báo cáo thiếu hàng trong kiện giao nhận.','{}',NULL,NULL,NULL,'{}');
  ASSERT EXISTS(SELECT 1 FROM public.risk_reports r WHERE r.id=report_id
    AND r.order_id=delivery AND r.reported_by=customer),'Customer report missing or linked to wrong order';
  PERFORM set_config('request.jwt.claim.sub',staff::text,true);
  PERFORM public.save_goods_recovery(delivery,driver,clock_timestamp(),'appropriation',
    'Test: verified custody and appropriation',800000,10,'lock',3);
  SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
  ASSERT c.approved_at IS NULL AND c.gross_amount=1200000,'Invalid proposal';
  ASSERT public.get_goods_recovery_context(delivery)->'case'->>'id'=c.id::text
    AND (public.get_goods_recovery_context(delivery)->'wallet'->>'balance')::bigint=200000,
    'Staff view missing proposal or available balance';
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'approve');
    RAISE EXCEPTION 'Support approved a financial decision';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  PERFORM set_config('request.jwt.claim.sub',driver::text,true);
  ASSERT NOT EXISTS(SELECT 1 FROM public.driver_goods_recoveries WHERE order_id=delivery),'Unapproved draft visible to driver';
  PERFORM set_config('request.jwt.claim.sub',admin_id::text,true);
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'approve');
    RAISE EXCEPTION 'Unreconciled pickup advance was charged again';
  EXCEPTION WHEN invalid_parameter_value THEN
    ASSERT SQLERRM='RECOVERY_ADVANCE_UNRECONCILED','Unexpected settlement error';
  END;
  RESET ROLE;
  ASSERT NOT EXISTS(SELECT 1 FROM public.driver_wallet_transactions WHERE order_id=delivery
    AND transaction_type='goods_recovery_charge'),'Blocked approval left a wallet debit';
  INSERT INTO public.customer_wallet_transactions(customer_id,order_id,transaction_type,amount,available_delta,idempotency_key)
  VALUES(customer,delivery,'risk_credit',100000,100000,'recovery:credit:'||delivery);
  SET LOCAL ROLE authenticated;
  PERFORM public.change_goods_recovery(delivery,c.version,'approve');
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'approve');
    RAISE EXCEPTION 'Replayed approval';
  EXCEPTION WHEN serialization_failure THEN NULL;
  END;
  RESET ROLE;
  SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
  initial_lock := c.locked_until;
  ASSERT c.amount_due=1100000 AND c.amount_collected=200000 AND c.points=10
    AND c.locked_until=c.approved_at+interval '72 hours','Incorrect approval amounts or lock';
  ASSERT (SELECT sum(held_delta) FROM public.driver_wallet_transactions WHERE driver_id=driver)=100000,'COD hold used';
  ASSERT EXISTS(SELECT 1 FROM public.notifications WHERE user_id=driver AND goods_recovery_id=c.id),'Missing approval notification';
  ASSERT NOT EXISTS(SELECT 1 FROM private.road_driver_candidates(next_order) eligible WHERE eligible.user_id=driver),
    'Locked driver remained an automatic candidate';
  PERFORM private.record_driver_offer_refusal(next_order,driver,'pending',c.approved_at,true);
  ASSERT NOT EXISTS(SELECT 1 FROM public.order_status_logs WHERE order_id=next_order AND logged_by=driver
    AND title='Tài xế từ chối lời mời'),'Blocked driver penalized for an expired invitation';
  BEGIN
    UPDATE public.orders SET driver_id=driver WHERE id=next_order;
    RAISE EXCEPTION 'Locked driver assigned an order';
  EXCEPTION WHEN insufficient_privilege THEN
    ASSERT SQLERRM='DRIVER_ACCEPTANCE_LOCKED','Unexpected assignment error';
  END;
  UPDATE public.drivers SET acceptance_locked_until=clock_timestamp()+interval '30 minutes' WHERE user_id=driver;

  PERFORM set_config('request.jwt.claim.sub',customer::text,true);
  SET LOCAL ROLE authenticated;
  ASSERT NOT EXISTS(SELECT 1 FROM public.driver_goods_recoveries WHERE order_id=delivery),'Case visible to unrelated customer';
  PERFORM set_config('request.jwt.claim.sub',driver::text,true);
  ASSERT (public.list_my_review_violations(NULL,0)->>'active_points')::int=10,'Points absent from driver screen';
  PERFORM public.change_goods_recovery(delivery,c.version,'appeal','Test: review evidence',ARRAY[photo_id]);
  ASSERT (public.list_my_review_violations(NULL,0)->>'active_points')::int=0,'Pending points still count';
  ASSERT public.get_driver_acceptance_state()->>'locked_until' IS NOT NULL
    AND public.get_driver_acceptance_state()->>'goods_recovery_until' IS NULL,'Appeal cleared the operational lock';
  SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
  PERFORM set_config('request.jwt.claim.sub',admin_id::text,true);
  ASSERT EXISTS (SELECT 1 FROM public.notifications
    WHERE user_id=admin_id AND goods_recovery_id=c.id
      AND title='Tài xế vừa gửi kháng cáo truy thu' AND NOT is_read),
    'Admin did not receive the submitted appeal';
  PERFORM set_config('request.jwt.claim.sub',driver::text,true);
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'withdraw');
    ASSERT EXISTS(SELECT 1 FROM public.driver_goods_recoveries WHERE order_id=delivery
      AND appeal_state='withdrawn' AND locked_until IS NOT NULL),'Withdrawal did not resume the lock';
    RAISE EXCEPTION SQLSTATE 'G0001';
  EXCEPTION WHEN SQLSTATE 'G0001' THEN NULL;
  END;
  PERFORM set_config('request.jwt.claim.sub',admin_id::text,true);
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'collect');
    RAISE EXCEPTION 'Collected during appeal';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'revoked','Test: skipped CSKH');
    RAISE EXCEPTION 'Admin skipped support review';
  EXCEPTION WHEN invalid_parameter_value THEN
    ASSERT SQLERRM='RECOVERY_APPEAL_REVIEW_REQUIRED','Unexpected appeal review rejection';
  END;
  PERFORM set_config('request.jwt.claim.sub',staff::text,true);
  ASSERT public.get_goods_recovery_context(delivery)->'case'->'appeal_proofs' @> jsonb_build_array(photo_id),
    'Appeal evidence unavailable to Support';
  PERFORM public.review_goods_recovery_appeal(delivery,c.version,'revoked',
    'Ảnh và biên bản xác nhận không có thiếu hàng.');
  SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
  ASSERT c.appeal_state='pending' AND c.appeal_reviewed_at IS NOT NULL
    AND c.amount_collected=200000,'Support review changed the wallet or closed the appeal';
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'revoked','Test: Support decides');
    RAISE EXCEPTION 'Support approved an appeal';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('request.jwt.claim.sub',admin_id::text,true);
  ASSERT EXISTS (SELECT 1 FROM public.notifications
    WHERE user_id=admin_id AND goods_recovery_id=c.id
      AND title='Kháng cáo truy thu chờ Admin duyệt' AND NOT is_read),
    'Admin did not receive the CSKH proposal';
  BEGIN
    PERFORM public.change_goods_recovery(delivery,c.version,'revoked','Test: evidence accepted');
    SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
    ASSERT c.amount_collected=0 AND c.amount_refunded=200000 AND c.points=0,
      'Approval of revocation did not refund the whole charge';
    RAISE EXCEPTION SQLSTATE 'G0002';
  EXCEPTION WHEN SQLSTATE 'G0002' THEN NULL;
  END;
  SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
  PERFORM public.change_goods_recovery(delivery,c.version,'reduced','Test: reduced after review','{}',50000,2,1);
  RESET ROLE;
  SELECT * INTO STRICT c FROM public.driver_goods_recoveries WHERE order_id=delivery;
  ASSERT c.amount_collected=50000 AND c.amount_refunded=150000 AND c.points=2
    AND c.locked_until<initial_lock AND c.lock_days=1,'Reduction not applied';
  ASSERT (SELECT sum(available_delta) FROM public.driver_wallet_transactions WHERE driver_id=driver)=150000,'Incorrect refund';
  ASSERT EXISTS(SELECT 1 FROM public.notifications WHERE user_id=staff AND goods_recovery_id=c.id
    AND title='Có kháng cáo truy thu'),'Creator not notified';
  SET LOCAL ROLE authenticated;
  PERFORM public.change_goods_recovery(delivery,c.version,'revoked','Test: item recovered');
  RESET ROLE;
  ASSERT (SELECT sum(available_delta) FROM public.driver_wallet_transactions WHERE driver_id=driver)=200000,
    'Revocation did not restore the wallet';
  ASSERT NOT private.goods_recovery_locked(driver),'Revocation left a lock';
END;
$test$;
ROLLBACK;
