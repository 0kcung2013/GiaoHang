BEGIN;
SET LOCAL statement_timeout='35s';
SELECT set_config('giaohang.road_dispatch_requested','yes',true);
DO $test$
DECLARE customer uuid:=gen_random_uuid(); stranger uuid:=gen_random_uuid(); result jsonb; policy jsonb;
BEGIN
  INSERT INTO auth.users(id,email,email_confirmed_at) VALUES
    (customer,customer||'@page-test.invalid',clock_timestamp()),(stranger,stranger||'@page-test.invalid',clock_timestamp());
  policy:=jsonb_build_object('revision',-1,'values',private.business_settings_defaults()||'{"cargo_pricing_enabled":0}'::jsonb);
  INSERT INTO public.orders(customer_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code,recipient_name,created_at,business_policy)
  SELECT customer,'pending','Điểm lấy',80,160,'Điểm giao',80.01,160.01,
    'PAGE-'||lpad(i::text,4,'0'),'Nguyễn Minh Anh',timestamptz '2026-11-01 00:00:00+07'+i*interval '1 second',policy
  FROM generate_series(0,1005) i;
  INSERT INTO public.orders(customer_id,status,pickup_address,pickup_lat,pickup_lng,
    delivery_address,delivery_lat,delivery_lng,tracking_code,created_at,business_policy)
  VALUES(customer,'delivered','Lấy',80,160,'Giao',80.01,160.01,'HISTORY-DELIVERED','2026-10-31 23:59:59+07',policy),
    (customer,'cancelled','Lấy',80,160,'Giao',80.01,160.01,'HISTORY-CANCELLED','2026-11-01 00:00:00+07',policy),
    (stranger,'pending','Lấy',80,160,'Giao',80.01,160.01,'STRANGER',clock_timestamp(),policy);
  PERFORM set_config('request.jwt.claim.sub',customer::text,true);
  SET LOCAL ROLE authenticated;
  result:=public.list_customer_order_page(customer);
  ASSERT (result->>'total')::int=1006,'Count truncated to the REST row limit';
  ASSERT jsonb_array_length(result->'orders')=5,'Page not limited to five';
  ASSERT result->'orders'->0->>'tracking_code'='PAGE-1005','Newest order not first';
  result:=public.list_customer_order_page(customer,p_page=>201);
  ASSERT jsonb_array_length(result->'orders')=1 AND result->'orders'->0->>'tracking_code'='PAGE-0000','Last page incorrect';
  result:=public.list_customer_order_page(customer,p_page=>999);
  ASSERT (result->>'page')::int=201,'Out-of-range page not clamped';
  result:=public.list_customer_order_page(customer,p_query=>'page-1005');
  ASSERT (result->>'total')::int=1,'Case insensitive code search failed';
  result:=public.list_customer_order_page(customer,p_query=>'minh anh');
  ASSERT (result->>'total')::int=1006,'Recipient search failed';
  result:=public.list_customer_order_page(customer,p_query=>'%');
  ASSERT (result->>'total')::int=0,'Search wildcard interpreted as all orders';
  result:=public.list_customer_order_page(customer,p_history=>true,p_status=>'delivered');
  ASSERT (result->>'total')::int=1 AND result->'orders'->0->>'tracking_code'='HISTORY-DELIVERED','History status filter failed';
  result:=public.list_customer_order_page(customer,p_history=>true,
    p_from=>'2026-11-01 00:00:00+07',p_until=>'2026-11-02 00:00:00+07');
  ASSERT (result->>'total')::int=1 AND result->'orders'->0->>'tracking_code'='HISTORY-CANCELLED','Calendar date boundary failed';
  BEGIN
    PERFORM public.list_customer_order_page(stranger);
    RAISE EXCEPTION 'Read another customer page';
  EXCEPTION WHEN insufficient_privilege THEN ASSERT SQLERRM='ORDER_LIST_FORBIDDEN'; END;
  RESET ROLE;
  ASSERT NOT has_function_privilege('anon','public.list_customer_order_page(uuid,boolean,text,text,integer,timestamptz,timestamptz)','execute');
  ASSERT NOT (SELECT prosecdef FROM pg_proc WHERE oid='public.list_customer_order_page(uuid,boolean,text,text,integer,timestamptz,timestamptz)'::regprocedure),'List bypasses RLS';
  RAISE NOTICE 'PASS five-row pagination across 1006 orders, last page, search, status/date filtering and RLS';
END; $test$;
ROLLBACK;
