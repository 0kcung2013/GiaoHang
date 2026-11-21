BEGIN;
DO $test$
DECLARE employee uuid:=gen_random_uuid(); owner uuid:=gen_random_uuid(); invitation jsonb;
BEGIN
 INSERT INTO auth.users(id,email,email_confirmed_at) VALUES(employee,employee||'@employee-test.invalid',clock_timestamp()),(owner,owner||'@employee-test.invalid',clock_timestamp());
 UPDATE public.users SET customer_type='business',business_name='Test owner',business_address='Test address' WHERE id=owner;
 PERFORM set_config('request.jwt.claim.sub',employee::text,true);
 PERFORM public.choose_business_employee(true);
 ASSERT (SELECT business_employee_mode AND customer_type IS NULL FROM public.users WHERE id=employee);
 PERFORM public.choose_business_employee(false);
 ASSERT NOT (SELECT business_employee_mode FROM public.users WHERE id=employee);
 PERFORM public.choose_business_employee(true);
 SET LOCAL ROLE authenticated;
 BEGIN
  UPDATE public.users SET business_employee_mode=false WHERE id=employee;
  RAISE EXCEPTION 'Direct choice bypass allowed';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN
  UPDATE public.users SET customer_type='individual' WHERE id=employee;
  RAISE EXCEPTION 'Direct classification bypass allowed';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 RESET ROLE;
 BEGIN
  INSERT INTO public.orders(customer_id,status,pickup_address,pickup_lat,pickup_lng,delivery_address,delivery_lat,delivery_lng,delivery_fee,total_price,business_policy)
  VALUES(employee,'cancelled','Test',80,160,'Test',80.01,160.01,18000,18000,private.legacy_business_settings());
  RAISE EXCEPTION 'Waiting employee created order';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub',owner::text,true);
 invitation:=public.business_membership_command('invite',employee||'@employee-test.invalid');
 PERFORM set_config('request.jwt.claim.sub',employee::text,true);
 PERFORM public.business_membership_command('accept',NULL,(invitation->>'id')::uuid);
 ASSERT public.get_business_workspace()->>'owner_id'=owner::text;
 ASSERT (SELECT customer_type='individual' AND business_employee_mode FROM public.users WHERE id=employee);
 BEGIN
  PERFORM public.choose_business_employee(false);
  RAISE EXCEPTION 'Accepted employee reset choice';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub',owner::text,true);
 PERFORM public.business_membership_command('revoke',NULL,(invitation->>'id')::uuid);
 ASSERT NOT EXISTS(SELECT 1 FROM public.business_memberships WHERE member_id=employee AND status='active');
END; $test$;
ROLLBACK;
