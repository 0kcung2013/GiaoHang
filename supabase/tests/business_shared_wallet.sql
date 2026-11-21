-- Synthetic fixtures only. Every change rolls back.
BEGIN;
DO $test$
DECLARE owner uuid:=gen_random_uuid(); employee uuid:=gen_random_uuid(); stranger uuid:=gen_random_uuid();
 seed uuid:=gen_random_uuid(); invitation jsonb; paid jsonb; retry jsonb; payload jsonb; policy jsonb;
 request_id uuid:=gen_random_uuid(); created_order uuid; payment_session uuid:=gen_random_uuid(); callback_result record; fee bigint; balance bigint;
BEGIN
 INSERT INTO auth.users(id,email,email_confirmed_at) VALUES
 (owner,owner||'@business-test.invalid',clock_timestamp()),
 (employee,employee||'@business-test.invalid',clock_timestamp()),
 (stranger,stranger||'@business-test.invalid',clock_timestamp());
 UPDATE public.users SET customer_type='business',business_name='Synthetic business',business_address='Test address',full_name='Owner' WHERE id=owner;
 UPDATE public.users SET customer_type='individual',full_name='Employee' WHERE id=employee;
 UPDATE public.users SET customer_type='individual',full_name='Stranger' WHERE id=stranger;
 INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,delivery_address,delivery_lat,delivery_lng,delivery_fee,total_price,business_policy)
 VALUES(seed,owner,'cancelled','Seed',80,160,'Seed',80.01,160.01,18000,18000,private.legacy_business_settings());
 INSERT INTO public.customer_wallet_transactions(customer_id,order_id,transaction_type,amount,available_delta,idempotency_key)
 VALUES(owner,seed,'delivery_credit',200000,200000,seed::text);
 PERFORM set_config('request.jwt.claim.sub',owner::text,true);
 invitation:=public.business_membership_command('invite',employee||'@business-test.invalid');
 ASSERT invitation->>'status'='pending';
 PERFORM set_config('request.jwt.claim.sub',stranger::text,true);
 BEGIN
  PERFORM public.business_membership_command('accept',NULL,(invitation->>'id')::uuid);
  RAISE EXCEPTION 'Stranger accepted invitation';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub',employee::text,true);
 PERFORM public.business_membership_command('accept',NULL,(invitation->>'id')::uuid);
 ASSERT public.get_business_workspace()->>'owner_id'=owner::text;
 ASSERT NOT (public.get_business_workspace() ? 'members');
 PERFORM public.set_customer_wallet_pin('001234',NULL);
 policy:=private.order_fee_policy(employee,private.current_business_settings());
 ASSERT policy->>'customer_type'='business';
 payload:=jsonb_build_object('business_owner_id',owner,'pickup_address','Pickup','pickup_lat',80,'pickup_lng',160,
 'delivery_address','Delivery','delivery_lat',80.01,'delivery_lng',160.01,'goods_value',50000,'cod_collection_amount',0,
 'delivery_fee_payer','sender','quoted_distance_m',2000,'settings_revision',policy->>'revision');
 payload:=payload||jsonb_build_object('delivery_fee',private.calculate_business_cargo_order_fee(payload,policy));
 payload:=payload||jsonb_build_object('quoted_customer_fee',private.customer_platform_fee((payload->>'delivery_fee')::numeric,policy));
 fee:=(payload->>'delivery_fee')::bigint+(payload->>'quoted_customer_fee')::bigint;
 paid:=public.create_customer_order_with_wallet(payload,request_id,'999999');
 ASSERT paid->>'code'='PIN_INVALID';
 paid:=public.create_customer_order_with_wallet(payload,request_id,'001234');
 ASSERT paid->>'ok'='true';
 ASSERT paid->'order'->>'customer_id'=employee::text;
 ASSERT paid->'order'->>'business_owner_id'=owner::text;
 created_order:=(paid->'order'->>'id')::uuid;
 ASSERT (SELECT sum(available_delta) FROM public.customer_wallet_transactions WHERE customer_id=owner)=200000-fee;
 ASSERT NOT EXISTS(SELECT 1 FROM public.customer_wallet_transactions WHERE customer_id=employee);
 ASSERT EXISTS(SELECT 1 FROM public.business_audit_events a WHERE a.order_id=created_order AND a.event_type='wallet_entry');
 retry:=public.create_customer_order_with_wallet(payload,request_id,NULL);
 ASSERT retry->'order'->>'id'=created_order::text;
 ASSERT (SELECT count(*) FROM public.customer_wallet_transactions t WHERE t.order_id=created_order)=1;
 SET LOCAL ROLE authenticated;
 BEGIN
  PERFORM public.get_business_activity(owner,'transactions',now()-interval '1 day',now()+interval '1 day');
  RAISE EXCEPTION 'Employee read owner ledger';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 ASSERT NOT EXISTS(SELECT 1 FROM public.customer_wallet_transactions WHERE customer_id=owner);
 BEGIN
  INSERT INTO public.business_memberships(owner_id,member_id,invited_email,status) VALUES(owner,stranger,'fake@test.invalid','active');
  RAISE EXCEPTION 'Direct membership insert allowed';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 RESET ROLE;
 INSERT INTO public.order_payment_sessions(id,customer_id,provider_txn_ref,amount,order_payload,expires_at)
 VALUES(payment_session,employee,payment_session::text,fee,payload||jsonb_build_object('_business_policy',policy),clock_timestamp()+interval '10 minutes');
 PERFORM set_config('request.jwt.claim.sub',owner::text,true);
 SET LOCAL ROLE authenticated;
 ASSERT EXISTS(SELECT 1 FROM public.orders WHERE id=created_order);
 ASSERT jsonb_array_length(public.get_business_activity(owner,'orders',now()-interval '1 day',now()+interval '1 day')->'rows')=1;
 ASSERT public.get_business_activity(owner,'orders',now()-interval '1 day',now()+interval '1 day')->'rows'->0->>'id'=created_order::text;
 ASSERT (public.get_business_activity(owner,'transactions',now()-interval '1 day',now()+interval '1 day')->'rows'->0->'metadata'->>'balance_before')::bigint=200000;
 ASSERT (public.get_business_activity(owner,'transactions',now()-interval '1 day',now()+interval '1 day')->'rows'->0->'metadata'->>'balance_after')::bigint=200000-fee;
 RESET ROLE;
 BEGIN
  UPDATE public.users SET customer_type='business' WHERE id=employee;
  RAISE EXCEPTION 'Employee changed classification';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM public.business_membership_command('revoke',NULL,(invitation->>'id')::uuid);
 -- Refund uses the order snapshot even after revocation.
 UPDATE public.orders SET status='cancelled',cancelled_at=clock_timestamp() WHERE id=created_order;
 ASSERT (SELECT sum(available_delta) FROM public.customer_wallet_transactions WHERE customer_id=owner)=200000;
 PERFORM set_config('request.jwt.claim.sub',employee::text,true);
 BEGIN
  PERFORM public.create_customer_order_with_wallet(payload,gen_random_uuid(),'001234');
  RAISE EXCEPTION 'Revoked membership spent';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 ASSERT (SELECT sum(available_delta) FROM public.customer_wallet_transactions WHERE customer_id=owner)=200000;
 PERFORM set_config('request.jwt.claim.sub','',true);
 SELECT * INTO callback_result FROM public.complete_customer_order_payment(payment_session::text,'synthetic-success',true,'00');
 ASSERT callback_result.status='refunded' AND NOT callback_result.activated;
 ASSERT (SELECT sum(available_delta) FROM public.customer_wallet_transactions WHERE customer_id=owner)=200000+fee;
 PERFORM public.complete_customer_order_payment(payment_session::text,'synthetic-success',true,'00');
 ASSERT (SELECT sum(available_delta) FROM public.customer_wallet_transactions WHERE customer_id=owner)=200000+fee;
 ASSERT NOT EXISTS(SELECT 1 FROM public.customer_wallet_transactions WHERE customer_id=employee);
 ASSERT EXISTS(SELECT 1 FROM public.business_audit_events WHERE membership_id=(invitation->>'id')::uuid AND event_type='membership_revoke');
END; $test$;
ROLLBACK;
