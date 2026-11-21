-- Atomic amendments and authorization. All accounts/orders/audit/network fixtures roll back.
BEGIN;
SET LOCAL statement_timeout='25s';
SELECT set_config('giaohang.road_dispatch_requested','yes',true);
DO $test$
DECLARE
  customer uuid:=gen_random_uuid(); other_customer uuid:=gen_random_uuid(); driver uuid:=gen_random_uuid();
  owner_id uuid:=gen_random_uuid(); employee uuid:=gen_random_uuid(); business_order_id uuid:=gen_random_uuid();
  v_order_id uuid:=gen_random_uuid(); paid_id uuid:=gen_random_uuid(); result jsonb;
  before_order public.orders%ROWTYPE; updated public.orders%ROWTYPE; policy jsonb;
BEGIN
  ASSERT private.calculate_business_cargo_order_fee('{"quoted_distance_m":12000}',private.legacy_business_settings())=66000,
    'Legacy quote must match the Flutter fallback';
  INSERT INTO auth.users(id,email,email_confirmed_at) VALUES
    (customer,customer||'@edit-test.invalid',clock_timestamp()),
    (other_customer,other_customer||'@edit-test.invalid',clock_timestamp()),
    (driver,driver||'@edit-test.invalid',clock_timestamp());
  UPDATE public.users SET customer_type='individual' WHERE id IN (customer,other_customer);
  policy:=jsonb_build_object('revision',-1,'platform_fee_version',1,'values',
    private.business_settings_defaults()||'{"base_fee":18000,"included_distance_m":2000,"standard_per_km":5000,
      "rounding_unit":1000,"cargo_pricing_enabled":0,"customer_individual_fee_bps":200,"driver_platform_fee_bps":100}'::jsonb);
  INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,recipient_name,recipient_phone,item_name,
    delivery_fee,total_price,payment_method,payment_status,business_policy)
  VALUES(v_order_id,customer,'pending','Điểm lấy cũ',10.78,106.7,'Điểm giao cũ',10.79,106.71,
    'Người nhận cũ','0901234567','Hộp bánh',18000,18000,'cash','not_required',policy);
  SELECT * INTO before_order FROM public.orders WHERE id=v_order_id;
  ASSERT before_order.customer_platform_fee_amount=360, 'Fixture customer platform fee';
  PERFORM set_config('request.jwt.claim.sub',customer::text,true);
  SET LOCAL ROLE authenticated;
  result:=public.update_customer_order(v_order_id,before_order.updated_at,
    '{"recipient_name":"Người nhận mới","note":"Gọi trước khi giao"}');
  ASSERT result->>'recipient_name'='Người nhận mới','Contact amendment failed';
  BEGIN
    UPDATE public.orders SET pickup_lat=10.8 WHERE id=v_order_id;
    RAISE EXCEPTION 'Direct amendment bypassed RPC';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    INSERT INTO public.order_status_logs(order_id,status,title,description,logged_by,details)
    VALUES(v_order_id,'pending','Khách hàng chỉnh sửa đơn','Giả mạo',customer,'{"before":{},"after":{}}');
    RAISE EXCEPTION 'Client forged amendment audit';
  EXCEPTION WHEN insufficient_privilege THEN ASSERT SQLERRM='ORDER_EDIT_AUDIT_SERVER_OWNED'; END;
  RESET ROLE;
  SELECT * INTO updated FROM public.orders WHERE id=v_order_id;
  ASSERT updated.delivery_fee=before_order.delivery_fee AND updated.customer_platform_fee_amount=360,'Contact edit repriced';
  ASSERT (SELECT count(*)=1 FROM public.order_status_logs WHERE order_id=v_order_id
    AND title='Khách hàng chỉnh sửa đơn' AND logged_by=customer
    AND details->'before'->>'recipient_name'='Người nhận cũ'
    AND details->'after'->>'recipient_name'='Người nhận mới'),'Missing structured audit';
  ASSERT updated.assignment_expires_at IS NOT DISTINCT FROM before_order.assignment_expires_at,'Search deadline changed';
  BEGIN
    PERFORM public.update_customer_order(v_order_id,updated.updated_at,'{"delivery_fee":1}');
    RAISE EXCEPTION 'Client changed finance';
  EXCEPTION WHEN invalid_parameter_value THEN ASSERT SQLERRM='ORDER_EDIT_INVALID_FIELDS'; END;
  BEGIN
    PERFORM public.update_customer_order(v_order_id,updated.updated_at-interval '1 second','{"note":"Stale"}');
    RAISE EXCEPTION 'Stale version saved';
  EXCEPTION WHEN serialization_failure THEN ASSERT SQLERRM='ORDER_EDIT_STALE'; END;
  PERFORM set_config('request.jwt.claim.sub',other_customer::text,true);
  BEGIN
    PERFORM public.update_customer_order(v_order_id,updated.updated_at,'{"note":"Other user"}');
    RAISE EXCEPTION 'Other customer edited order';
  EXCEPTION WHEN insufficient_privilege THEN ASSERT SQLERRM='ORDER_EDIT_FORBIDDEN'; END;
  PERFORM set_config('request.jwt.claim.sub',customer::text,true);
  -- Simulate an outstanding offer; changing the route must clear it without rejection/lock points.
  UPDATE public.orders SET offered_driver_id=driver,offer_expires_at=clock_timestamp()+interval '30 seconds'
    WHERE id=v_order_id;
  SELECT * INTO updated FROM public.orders WHERE id=v_order_id;
  BEGIN
    PERFORM public.update_customer_order(v_order_id,updated.updated_at,'{"delivery_lat":10.81}');
    RAISE EXCEPTION 'Missing quote accepted';
  EXCEPTION WHEN invalid_parameter_value THEN ASSERT SQLERRM='ORDER_EDIT_QUOTE_REQUIRED'; END;
  SET LOCAL ROLE authenticated;
  result:=public.update_customer_order(v_order_id,updated.updated_at,
    '{"delivery_lat":10.81,"quoted_distance_m":4000,"quoted_delivery_fee":28000}');
  RESET ROLE;
  ASSERT (result->>'delivery_fee')::numeric=28000,'Server cash fee wrong';
  ASSERT (result->>'customer_platform_fee_amount')::bigint=560,'Customer platform fee wrong';
  ASSERT (result->>'platform_fee_amount')::bigint=280,'Driver platform fee wrong';
  ASSERT (result->>'total_price')::numeric=28560,'Order total wrong';
  ASSERT (result->>'driver_net_earning')::bigint=27720,'Driver net wrong';
  ASSERT (result->>'receiver_collection_amount')::bigint=28560,'Receiver collection wrong';
  ASSERT result->>'offered_driver_id' IS NULL AND result->>'offer_expires_at' IS NULL,'Stale offer retained';
  ASSERT result->'rejected_by'=to_jsonb(before_order.rejected_by),'Edit counted as rejection';
  ASSERT result->>'delivery_eta' IS NULL AND result->>'estimated_delivery_at' IS NULL,'Stale ETA retained';
  SELECT * INTO updated FROM public.orders WHERE id=v_order_id;
  BEGIN
    UPDATE public.orders SET delivery_fee=1 WHERE id=v_order_id;
    RAISE EXCEPTION 'Finance scope leaked after command';
  EXCEPTION WHEN insufficient_privilege THEN ASSERT SQLERRM='ORDER_FINANCE_SNAPSHOT_IMMUTABLE'; END;
  -- A concurrent acceptance wins under the row lock, so no contact/location edit can follow it.
  UPDATE public.orders SET driver_id=driver,status='assigned' WHERE id=v_order_id;
  SELECT * INTO updated FROM public.orders WHERE id=v_order_id;
  BEGIN
    PERFORM public.update_customer_order(v_order_id,updated.updated_at,'{"note":"After acceptance"}');
    RAISE EXCEPTION 'Assigned order edited';
  EXCEPTION WHEN invalid_parameter_value THEN ASSERT SQLERRM='ORDER_EDIT_LOCKED'; END;
  -- Paid methods preserve their ledger/snapshot; same-fee route edits remain usable.
  FOREACH policy IN ARRAY ARRAY[jsonb_build_object('method','wallet'),jsonb_build_object('method','vnpay')] LOOP
    paid_id:=gen_random_uuid();
    INSERT INTO public.orders(id,customer_id,status,pickup_address,pickup_lat,pickup_lng,
      delivery_address,delivery_lat,delivery_lng,recipient_name,recipient_phone,item_name,
      delivery_fee,total_price,payment_method,payment_status,business_policy,delivery_fee_payer,payment_mode,paid_at)
    VALUES(paid_id,customer,'pending','Lấy',10.78,106.7,'Giao',10.79,106.71,
      'Người nhận','0901234567','Hộp bánh',18000,18000,policy->>'method','paid',before_order.business_policy,'sender','prepaid',clock_timestamp());
    SELECT * INTO updated FROM public.orders WHERE id=paid_id;
    BEGIN
      PERFORM public.update_customer_order(paid_id,updated.updated_at,
        '{"delivery_lat":10.81,"quoted_distance_m":4000,"quoted_delivery_fee":28000}');
      RAISE EXCEPTION 'Paid fee was repriced';
    EXCEPTION WHEN invalid_parameter_value THEN ASSERT SQLERRM='ORDER_EDIT_PAID_FEE_LOCKED'; END;
    result:=public.update_customer_order(paid_id,updated.updated_at,
      '{"delivery_lat":10.791,"quoted_distance_m":1900,"quoted_delivery_fee":18000}');
    ASSERT result->>'payment_status'='paid' AND (result->>'delivery_fee')::numeric=18000,'Same-fee paid edit failed';
  END LOOP;
  ASSERT NOT has_function_privilege('anon','public.update_customer_order(uuid,timestamptz,jsonb)','execute'),'Anonymous edit allowed';
  ASSERT NOT has_function_privilege('authenticated','private.guard_customer_order_edit()','execute'),'Private guard exposed';
  INSERT INTO auth.users(id,email,email_confirmed_at) VALUES
    (owner_id,owner_id||'@edit-test.invalid',clock_timestamp()),(employee,employee||'@edit-test.invalid',clock_timestamp());
  UPDATE public.users SET customer_type='business',business_name='Doanh nghiệp thử',business_address='Địa chỉ thử' WHERE id=owner_id;
  INSERT INTO public.business_memberships(owner_id,member_id,invited_email,status)
    VALUES(owner_id,employee,employee||'@edit-test.invalid','active');
  INSERT INTO public.orders(id,customer_id,business_owner_id,created_by_user_id,status,
    pickup_address,pickup_lat,pickup_lng,delivery_address,delivery_lat,delivery_lng,
    recipient_name,recipient_phone,item_name,delivery_fee,payment_method,payment_status,business_policy)
  VALUES(business_order_id,employee,owner_id,employee,'pending','Lấy',80,160,'Giao',80.01,160.01,
    'Người nhận','0901234567','Bánh',18000,'cash','not_required',before_order.business_policy);
  PERFORM set_config('request.jwt.claim.sub',employee::text,true);
  SELECT * INTO updated FROM public.orders WHERE id=business_order_id;
  result:=public.update_customer_order(business_order_id,updated.updated_at,'{"note":"Còn là thành viên"}');
  UPDATE public.business_memberships SET status='revoked' WHERE member_id=employee;
  SELECT * INTO updated FROM public.orders WHERE id=business_order_id;
  BEGIN
    PERFORM public.update_customer_order(business_order_id,updated.updated_at,'{"note":"Đã bị thu hồi"}');
    RAISE EXCEPTION 'Revoked employee amended business order';
  EXCEPTION WHEN insufficient_privilege THEN ASSERT SQLERRM='ORDER_EDIT_FORBIDDEN'; END;
  PERFORM set_config('request.jwt.claim.sub',customer::text,true);
  UPDATE auth.users SET banned_until=clock_timestamp()+interval '1 day' WHERE id=customer;
  BEGIN
    PERFORM public.update_customer_order(v_order_id,updated.updated_at,'{"note":"Banned actor"}');
    RAISE EXCEPTION 'Disabled account edited order';
  EXCEPTION WHEN insufficient_privilege THEN ASSERT SQLERRM='ACCOUNT_DISABLED'; END;
  RAISE NOTICE 'PASS customer edit: auth, direct writes, stale version, acceptance, quote, cash/platform fees, paid snapshots, audit and offer cleanup';
END; $test$;
ROLLBACK;
