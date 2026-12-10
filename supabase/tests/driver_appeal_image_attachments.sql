-- Synthetic appeals and URI references. The transaction rolls back every write.
BEGIN;
SELECT set_config('giaohang.road_dispatch_requested', 'yes', true);
DO $test$
DECLARE
  driver uuid := gen_random_uuid();
  other_driver uuid := gen_random_uuid();
  customer uuid := gen_random_uuid();
  staff uuid := gen_random_uuid();
  administrator uuid := gen_random_uuid();
  delivery uuid := gen_random_uuid();
  review_delivery uuid := gen_random_uuid();
  recovery uuid := gen_random_uuid();
  review uuid := gen_random_uuid();
  driver_profile uuid;
  photo uuid := gen_random_uuid();
  recovery_ticket uuid;
  review_ticket uuid;
  prefix text := 'r2://media/users/' || driver || '/order-cargo/' || delivery || '/support-chat/';
  review_prefix text := 'r2://media/users/' || driver || '/order-cargo/' || review_delivery || '/support-chat/';
  images text[];
  handled integer;
BEGIN
  ASSERT NOT has_function_privilege('anon',
    'public.submit_driver_appeal_with_images(uuid,integer,text,uuid[],text[])', 'EXECUTE');
  INSERT INTO auth.users(id,email,email_confirmed_at)
  SELECT id, id || '@appeal-image-test.invalid', clock_timestamp()
  FROM unnest(ARRAY[driver, other_driver, customer, staff, administrator]) id;
  UPDATE public.users SET role = 'driver' WHERE id IN (driver, other_driver);
  UPDATE public.users SET role = 'support' WHERE id = staff;
  UPDATE public.users SET role = 'admin' WHERE id = administrator;
  INSERT INTO public.drivers(user_id,is_available,approval_status) VALUES (driver,false,'approved')
  ON CONFLICT (user_id) DO UPDATE SET is_available = false, approval_status = 'approved'
  RETURNING id INTO driver_profile;
  INSERT INTO public.orders(id,customer_id,driver_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code)
  SELECT id,customer,driver,'delivered','Test',80,160,'Test',80.001,160,'APPEAL-IMAGE-' || id
  FROM unnest(ARRAY[delivery,review_delivery]) id;
  INSERT INTO public.driver_goods_recoveries(id,order_id,driver_id,created_by,tracking_code,driver_name,
    occurred_at,category,reason,loss_amount,points,measure,lock_days,approved_at,approved_by)
  VALUES (recovery,delivery,driver,staff,'APPEAL-IMAGE-' || delivery,'Fixture',
    clock_timestamp(),'missing','Test',50000,2,'warning',0,clock_timestamp(),administrator);
  INSERT INTO public.order_delivery_proofs(id,order_id,driver_id,stage,storage_path)
  VALUES (photo,review_delivery,driver,'delivery','r2://media/orders/' || review_delivery || '/delivery-proofs/delivery/photos/test.jpg');
  INSERT INTO public.reviews(id,order_id,reviewer_id,reviewee_id,driver_id,direction,rating)
  VALUES (review,review_delivery,customer,driver,driver_profile,'customer_to_driver',3);
  UPDATE private.review_cases SET state = 'closed', outcome = 'confirmed', points = 2 WHERE review_id = review;

  SELECT array_agg(prefix || i || '.jpg' ORDER BY i) INTO images FROM generate_series(1,5) i;
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', other_driver::text, true);
  BEGIN
    PERFORM public.submit_driver_appeal_with_images(recovery,0,'Test','{}',images);
    RAISE EXCEPTION 'Other driver submitted an appeal';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('request.jwt.claim.sub', driver::text, true);
  BEGIN
    PERFORM public.submit_driver_appeal_with_images(recovery,0,'Test','{}',images || ARRAY[prefix || 'six.jpg']);
    RAISE EXCEPTION 'More than five images accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.submit_driver_appeal_with_images(recovery,0,'Test','{}',ARRAY[review_prefix || 'wrong-order.jpg']);
    RAISE EXCEPTION 'Wrong order image accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.submit_driver_appeal_with_images(recovery,0,'Test','{}',
      ARRAY[replace(images[1], driver::text, other_driver::text)]);
    RAISE EXCEPTION 'Other owner image accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  ASSERT (SELECT appeal_state IS NULL AND driver_ticket_id IS NULL
    FROM public.driver_goods_recoveries WHERE id = recovery);
  PERFORM public.submit_driver_appeal_with_images(recovery,0,'Bàn giao đúng địa chỉ','{}',images);
  PERFORM public.submit_driver_appeal_with_images(recovery,0,'Bàn giao đúng địa chỉ','{}',images);
  BEGIN
    PERFORM public.submit_driver_appeal_with_images(recovery,0,'Khác','{}',images);
    RAISE EXCEPTION 'Existing appeal accepted different data';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  SELECT driver_ticket_id INTO STRICT recovery_ticket FROM public.driver_goods_recoveries
  WHERE id = recovery AND appeal_state = 'pending' AND version = 1;
  ASSERT recovery_ticket IS NOT NULL;
  SELECT sum(regexp_count(body, '\[Ảnh đính kèm\]\(')) INTO handled FROM public.case_messages
  WHERE ticket_id = recovery_ticket AND sender_id = driver AND body LIKE 'Ảnh minh chứng kháng cáo%';
  ASSERT handled = 5, 'Missing images or duplicate messages after retry';

  PERFORM public.submit_driver_appeal_with_images(review,NULL,'Có ảnh giao hàng',ARRAY[photo],
    ARRAY[review_prefix || 'additional.jpg']);
  review_ticket := (public.list_my_review_violations(review)->'items'->0->>'driver_ticket_id')::uuid;
  ASSERT review_ticket IS NOT NULL AND review_ticket <> recovery_ticket;
  ASSERT EXISTS (SELECT 1 FROM public.case_messages WHERE ticket_id = review_ticket
    AND body LIKE '%additional.jpg)%');
  RESET ROLE;
  ASSERT EXISTS (SELECT 1 FROM private.review_cases WHERE review_id = review
    AND appeal_state = 'pending' AND appeal_proofs = ARRAY[photo]);

  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', staff::text, true);
  ASSERT (SELECT count(*) FROM public.case_messages WHERE ticket_id = recovery_ticket
    AND body LIKE 'Ảnh minh chứng kháng cáo%') = 2;
  PERFORM set_config('request.jwt.claim.sub', administrator::text, true);
  ASSERT (SELECT count(*) FROM public.case_messages WHERE ticket_id = recovery_ticket
    AND body LIKE 'Ảnh minh chứng kháng cáo%') = 2;
  PERFORM set_config('request.jwt.claim.sub', customer::text, true);
  ASSERT NOT EXISTS (SELECT 1 FROM public.case_messages WHERE ticket_id IN (recovery_ticket,review_ticket));
  RESET ROLE;
  RAISE NOTICE 'Appeal images saved for both case types with max five, ownership, retry and staff visibility';
END;
$test$;
ROLLBACK;
