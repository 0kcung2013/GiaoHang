CREATE OR REPLACE FUNCTION public.update_customer_order(p_order_id uuid,p_expected_updated_at timestamptz,p_changes jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE
  actor uuid:=auth.uid(); old_order public.orders%ROWTYPE; draft public.orders%ROWTYPE;
  result_order public.orders%ROWTYPE; changed_route boolean; changed_location boolean; fee_changed boolean:=false;
  meters numeric; fee bigint; customer_fee bigint; driver_fee bigint; direct_m double precision;
  before_values jsonb; after_values jsonb; previous_scope text;
  fields text[]:=ARRAY['pickup_address','pickup_lat','pickup_lng','delivery_address','delivery_lat','delivery_lng',
    'recipient_name','recipient_phone','item_name','item_description','note'];
BEGIN
  IF actor IS NULL THEN RAISE EXCEPTION 'ORDER_EDIT_FORBIDDEN' USING ERRCODE='42501'; END IF;
  IF jsonb_typeof(p_changes) IS DISTINCT FROM 'object' OR EXISTS (
    SELECT 1 FROM jsonb_object_keys(p_changes) k WHERE k<>ALL(fields||ARRAY['quoted_distance_m','quoted_delivery_fee'])
  ) THEN RAISE EXCEPTION 'ORDER_EDIT_INVALID_FIELDS' USING ERRCODE='22023'; END IF;
  PERFORM public.require_enabled_account();
  SELECT * INTO old_order FROM public.orders WHERE id=p_order_id FOR UPDATE;
  IF NOT FOUND OR old_order.customer_id<>actor THEN
    RAISE EXCEPTION 'ORDER_EDIT_FORBIDDEN' USING ERRCODE='42501'; END IF;
  IF old_order.business_owner_id IS NOT NULL AND
     private.business_owner(actor) IS DISTINCT FROM old_order.business_owner_id THEN
    RAISE EXCEPTION 'ORDER_EDIT_FORBIDDEN' USING ERRCODE='42501'; END IF;
  IF old_order.driver_id IS NOT NULL OR old_order.status NOT IN ('pending','confirmed')
    OR old_order.actual_picked_up_at IS NOT NULL OR old_order.risk_hold_report_id IS NOT NULL THEN
    RAISE EXCEPTION 'ORDER_EDIT_LOCKED' USING ERRCODE='22023'; END IF;
  IF p_expected_updated_at IS DISTINCT FROM old_order.updated_at THEN
    RAISE EXCEPTION 'ORDER_EDIT_STALE' USING ERRCODE='40001'; END IF;
  SELECT * INTO draft FROM jsonb_populate_record(old_order,p_changes-ARRAY['quoted_distance_m','quoted_delivery_fee']);
  draft.pickup_address:=btrim(draft.pickup_address); draft.delivery_address:=btrim(draft.delivery_address);
  draft.recipient_name:=btrim(draft.recipient_name); draft.recipient_phone:=btrim(draft.recipient_phone);
  draft.item_name:=btrim(draft.item_name); draft.item_description:=btrim(draft.item_description); draft.note:=btrim(draft.note);
  IF coalesce(length(draft.pickup_address),0) NOT BETWEEN 1 AND 1000
    OR coalesce(length(draft.delivery_address),0) NOT BETWEEN 1 AND 1000
    OR coalesce(length(draft.recipient_name),0) NOT BETWEEN 1 AND 200
    OR coalesce(draft.recipient_phone,'') !~ '^0[0-9]{9,10}$'
    OR coalesce(length(draft.item_name),0) NOT BETWEEN 1 AND 200
    OR length(draft.item_description)>1000 OR length(draft.note)>2000
    OR draft.note='FREEPICK_DEMO_PERSISTENT'
    OR NOT coalesce(draft.pickup_lat BETWEEN -90 AND 90 AND draft.delivery_lat BETWEEN -90 AND 90
      AND draft.pickup_lng BETWEEN -180 AND 180 AND draft.delivery_lng BETWEEN -180 AND 180,false)
  THEN RAISE EXCEPTION 'ORDER_EDIT_INVALID_FIELDS' USING ERRCODE='22023'; END IF;
  changed_route:=ROW(draft.pickup_lat,draft.pickup_lng,draft.delivery_lat,draft.delivery_lng)
    IS DISTINCT FROM ROW(old_order.pickup_lat,old_order.pickup_lng,old_order.delivery_lat,old_order.delivery_lng);
  changed_location:=changed_route OR ROW(draft.pickup_address,draft.delivery_address)
    IS DISTINCT FROM ROW(old_order.pickup_address,old_order.delivery_address);
  fee:=round(old_order.delivery_fee)::bigint;
  customer_fee:=old_order.customer_platform_fee_amount; driver_fee:=old_order.platform_fee_amount;
  IF changed_route THEN
    meters:=(p_changes->>'quoted_distance_m')::numeric;
    direct_m:=private.monitoring_distance_m(draft.pickup_lat,draft.pickup_lng,draft.delivery_lat,draft.delivery_lng);
    IF meters IS NULL OR NOT (meters BETWEEN 50 AND 1000000) OR direct_m<50 OR meters<direct_m*0.95
    THEN RAISE EXCEPTION 'ORDER_EDIT_QUOTE_REQUIRED' USING ERRCODE='22023'; END IF;
    fee:=private.calculate_business_cargo_order_fee(jsonb_build_object('quoted_distance_m',meters,
      'cargo_details',old_order.cargo_details,'item_weight_kg',old_order.item_weight_kg),
      coalesce(old_order.business_policy,private.legacy_business_settings()));
    IF fee IS DISTINCT FROM (p_changes->>'quoted_delivery_fee')::bigint THEN
      RAISE EXCEPTION 'ORDER_EDIT_QUOTE_CHANGED' USING ERRCODE='22023'; END IF;
    fee_changed:=fee IS DISTINCT FROM round(old_order.delivery_fee)::bigint;
    IF fee_changed AND
      (old_order.payment_method<>'cash' OR old_order.payment_status<>'not_required') THEN
      RAISE EXCEPTION 'ORDER_EDIT_PAID_FEE_LOCKED' USING ERRCODE='22023'; END IF;
    IF fee_changed THEN
      customer_fee:=round(fee*old_order.customer_platform_fee_rate_bps/10000.0)::bigint;
      driver_fee:=round(fee*old_order.platform_fee_rate_bps/10000.0)::bigint;
    END IF;
  END IF;
  SELECT jsonb_object_agg(k,to_jsonb(old_order)->k),jsonb_object_agg(k,to_jsonb(draft)->k)
  INTO before_values,after_values FROM unnest(fields) k
  WHERE to_jsonb(old_order)->k IS DISTINCT FROM to_jsonb(draft)->k;
  IF before_values IS NULL THEN RETURN to_jsonb(old_order); END IF;
  previous_scope:=current_setting('giaohang.customer_order_edit',true);
  PERFORM set_config('giaohang.customer_order_edit',p_order_id::text,true);
  UPDATE public.orders SET pickup_address=draft.pickup_address,pickup_lat=draft.pickup_lat,pickup_lng=draft.pickup_lng,
    delivery_address=draft.delivery_address,delivery_lat=draft.delivery_lat,delivery_lng=draft.delivery_lng,
    recipient_name=draft.recipient_name,recipient_phone=draft.recipient_phone,item_name=draft.item_name,
    item_description=draft.item_description,note=draft.note,
    delivery_fee=fee,customer_platform_fee_amount=customer_fee,platform_fee_amount=driver_fee,
    total_price=CASE WHEN fee_changed THEN fee+old_order.cod_collection_amount+customer_fee ELSE old_order.total_price END,
    driver_net_earning=CASE WHEN fee_changed THEN fee-driver_fee ELSE old_order.driver_net_earning END,
    receiver_collection_amount=CASE WHEN fee_changed THEN old_order.cod_collection_amount+
      CASE WHEN old_order.delivery_fee_payer='recipient' THEN fee+customer_fee ELSE 0 END ELSE old_order.receiver_collection_amount END,
    offered_driver_id=CASE WHEN changed_location THEN NULL ELSE old_order.offered_driver_id END,
    offer_expires_at=CASE WHEN changed_location THEN NULL ELSE old_order.offer_expires_at END,
    offered_pickup_route=CASE WHEN changed_location THEN NULL ELSE old_order.offered_pickup_route END,
    delivery_eta=CASE WHEN changed_route THEN NULL ELSE old_order.delivery_eta END,
    estimated_pickup_at=CASE WHEN changed_route THEN NULL ELSE old_order.estimated_pickup_at END,
    estimated_delivery_at=CASE WHEN changed_route THEN NULL ELSE old_order.estimated_delivery_at END
  WHERE id=p_order_id RETURNING * INTO result_order;
  PERFORM set_config('giaohang.customer_order_edit',coalesce(previous_scope,''),true);
  INSERT INTO public.order_status_logs(order_id,status,title,description,logged_by,details)
  VALUES(p_order_id,result_order.status,'Khách hàng chỉnh sửa đơn',
    'Đã cập nhật thông tin đơn trước khi tài xế nhận.',actor,
    jsonb_build_object('before',before_values,'after',after_values,'old_delivery_fee',old_order.delivery_fee,
      'delivery_fee',fee,'quoted_distance_m',meters));
  IF changed_location AND result_order.assignment_timed_out_at IS NULL
    AND result_order.assignment_expires_at>clock_timestamp() AND result_order.payment_status IN ('paid','not_required') THEN
    PERFORM private.request_road_dispatch(p_order_id);
  END IF;
  RETURN to_jsonb(result_order);
END; $fn$;
REVOKE ALL ON FUNCTION public.update_customer_order(uuid,timestamptz,jsonb) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.update_customer_order(uuid,timestamptz,jsonb) TO authenticated;
COMMENT ON FUNCTION public.update_customer_order(uuid,timestamptz,jsonb) IS
  'Creator-only amendment before acceptance, with row lock, optimistic version, original pricing, and audit.';
