-- Keep customer_id as the sender/contact. Snapshot the financial owner separately.
ALTER TABLE public.orders ADD COLUMN business_owner_id uuid REFERENCES public.users(id) ON DELETE RESTRICT;
ALTER TABLE public.orders ADD COLUMN created_by_user_id uuid REFERENCES public.users(id) ON DELETE RESTRICT;
CREATE INDEX orders_business_owner_created ON public.orders(business_owner_id,created_at DESC,id DESC) WHERE business_owner_id IS NOT NULL;
CREATE INDEX orders_creator ON public.orders(created_by_user_id) WHERE created_by_user_id IS NOT NULL;
ALTER TABLE public.order_payment_sessions ADD COLUMN business_owner_id uuid REFERENCES public.users(id) ON DELETE RESTRICT;
CREATE INDEX payment_sessions_business_owner ON public.order_payment_sessions(business_owner_id) WHERE business_owner_id IS NOT NULL;

CREATE FUNCTION private.lock_business_owner(p_actor uuid) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE owner uuid;
BEGIN
 IF EXISTS(SELECT 1 FROM public.users WHERE id=p_actor AND role='customer' AND customer_type='business') THEN
   IF NOT private.account_enabled(p_actor) THEN RAISE EXCEPTION 'BUSINESS_OWNER_UNAVAILABLE'; END IF;
   RETURN p_actor;
 END IF;
 SELECT owner_id INTO owner FROM public.business_memberships WHERE member_id=p_actor AND status='active' FOR SHARE;
 IF owner IS NOT NULL AND NOT private.account_enabled(owner) THEN RAISE EXCEPTION 'BUSINESS_OWNER_UNAVAILABLE'; END IF;
 RETURN owner;
END; $fn$;
REVOKE ALL ON FUNCTION private.lock_business_owner(uuid) FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.guard_business_order() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $fn$
BEGIN
 IF TG_OP='UPDATE' THEN
   IF ROW(NEW.business_owner_id,NEW.created_by_user_id) IS DISTINCT FROM ROW(OLD.business_owner_id,OLD.created_by_user_id) THEN
     RAISE EXCEPTION 'BUSINESS_ORDER_OWNER_IMMUTABLE'; END IF;
 ELSE
   IF current_user NOT IN ('postgres','service_role','supabase_admin') AND
      (NEW.business_owner_id IS NOT NULL OR NEW.created_by_user_id IS NOT NULL) THEN
     RAISE EXCEPTION 'BUSINESS_ORDER_COMMAND_REQUIRED'; END IF;
 END IF;
 RETURN NEW;
END; $fn$;
CREATE TRIGGER orders_business_owner_guard BEFORE INSERT OR UPDATE ON public.orders FOR EACH ROW EXECUTE FUNCTION private.guard_business_order();
REVOKE ALL ON FUNCTION private.guard_business_order() FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.capture_business_payment_session() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE owner uuid:=private.lock_business_owner(NEW.customer_id);
BEGIN
 IF NEW.order_payload ? 'business_owner_id' AND (NEW.order_payload->>'business_owner_id')::uuid IS DISTINCT FROM owner THEN
   RAISE EXCEPTION 'BUSINESS_MEMBERSHIP_CHANGED' USING ERRCODE='42501'; END IF;
 NEW.business_owner_id:=owner;
 NEW.order_payload:=NEW.order_payload||jsonb_build_object('business_owner_id',owner);
 RETURN NEW;
END; $fn$;
CREATE TRIGGER payment_session_business_owner BEFORE INSERT ON public.order_payment_sessions FOR EACH ROW EXECUTE FUNCTION private.capture_business_payment_session();
REVOKE ALL ON FUNCTION private.capture_business_payment_session() FROM PUBLIC,anon,authenticated,service_role;

-- All existing COD/refund/return commands insert into the same ledger. Redirect
-- using immutable order/session ownership, never current membership.
CREATE FUNCTION private.capture_business_wallet_entry() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE owner uuid; creator uuid; balance bigint;
BEGIN
 IF TG_OP='UPDATE' THEN
   IF OLD.metadata ? 'business_owner_id' AND
     ROW(NEW.customer_id,NEW.order_id,NEW.payment_session_id,NEW.amount,NEW.available_delta,NEW.status,NEW.idempotency_key)
     IS DISTINCT FROM ROW(OLD.customer_id,OLD.order_id,OLD.payment_session_id,OLD.amount,OLD.available_delta,OLD.status,OLD.idempotency_key) THEN
     RAISE EXCEPTION 'BUSINESS_LEDGER_IMMUTABLE'; END IF;
   IF OLD.metadata ? 'business_owner_id' THEN
     NEW.metadata := NEW.metadata || (OLD.metadata - 'payment_state' - 'order_payload');
   END IF;
   RETURN NEW;
 END IF;
 IF NEW.order_id IS NOT NULL THEN
   SELECT business_owner_id,customer_id INTO owner,creator FROM public.orders WHERE id=NEW.order_id;
 ELSE
   SELECT business_owner_id,customer_id INTO owner,creator FROM public.order_payment_sessions WHERE id=NEW.payment_session_id;
 END IF;
 IF owner IS NULL THEN RETURN NEW; END IF;
 NEW.customer_id:=owner;
 PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('customer-wallet:'||owner::text,0));
 SELECT COALESCE(sum(available_delta) FILTER(WHERE status='completed'),0) INTO balance FROM public.customer_wallet_transactions WHERE customer_id=owner;
 IF NEW.available_delta<0 AND balance+NEW.available_delta<0 AND NOT EXISTS(SELECT 1 FROM public.customer_wallet_transactions WHERE idempotency_key=NEW.idempotency_key) THEN RAISE EXCEPTION 'CUSTOMER_WALLET_INSUFFICIENT_BALANCE'; END IF;
 NEW.metadata:=NEW.metadata||jsonb_build_object('business_owner_id',owner,'created_by_user_id',creator,
   'actor_id',auth.uid(),'actor_name',COALESCE((SELECT full_name FROM public.users WHERE id=auth.uid()),'System'),
   'balance_before',balance,'balance_after',balance+NEW.available_delta);
 RETURN NEW;
END; $fn$;
CREATE TRIGGER customer_wallet_business_entry BEFORE INSERT OR UPDATE ON public.customer_wallet_transactions FOR EACH ROW EXECUTE FUNCTION private.capture_business_wallet_entry();
REVOKE ALL ON FUNCTION private.capture_business_wallet_entry() FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.audit_business_wallet_entry() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
BEGIN
 IF NEW.metadata ? 'business_owner_id' THEN
   PERFORM private.business_event((NEW.metadata->>'business_owner_id')::uuid,
     CASE WHEN TG_OP='INSERT' THEN 'wallet_entry' ELSE 'wallet_state_changed' END,NULL,NEW.order_id,NEW.id,
     jsonb_build_object('transaction_type',NEW.transaction_type,'amount',NEW.amount,'available_delta',NEW.available_delta,
       'metadata',NEW.metadata-'order_payload','previous_payment_state',CASE WHEN TG_OP='UPDATE' THEN OLD.metadata->>'payment_state' END));
 END IF;
 RETURN NEW;
END; $fn$;
CREATE TRIGGER customer_wallet_business_audit AFTER INSERT OR UPDATE ON public.customer_wallet_transactions FOR EACH ROW EXECUTE FUNCTION private.audit_business_wallet_entry();
REVOKE ALL ON FUNCTION private.audit_business_wallet_entry() FROM PUBLIC,anon,authenticated,service_role;
CREATE OR REPLACE FUNCTION private.order_fee_policy(p_customer_id uuid, p_policy jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE kind text;
BEGIN
 IF p_policy->>'platform_fee_version' IS DISTINCT FROM '1' THEN RETURN p_policy; END IF;
 IF p_policy ? 'customer_type' THEN RETURN p_policy; END IF;
 SELECT COALESCE(customer_type,'individual') INTO kind FROM public.users WHERE id=COALESCE(private.business_owner(p_customer_id),p_customer_id) AND role='customer';
 IF kind IS NULL THEN RAISE EXCEPTION 'CUSTOMER_ROLE_REQUIRED'; END IF;
 RETURN p_policy||jsonb_build_object('customer_type',kind);
END;
$function$;

CREATE OR REPLACE FUNCTION private.create_customer_order_with_policy(p_customer_id uuid, p_order_payload jsonb, p_payment_status text, p_paid_at timestamp with time zone, p_policy jsonb)
 RETURNS orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_order public.orders%ROWTYPE;
  v_business_owner uuid := private.lock_business_owner(p_customer_id);
  v_policy jsonb := private.order_fee_policy(p_customer_id,COALESCE(p_policy,private.current_business_settings()));
  v_traffic_demo_key text := NULLIF(p_order_payload->>'traffic_demo_key', '');
  v_item_weight_kg numeric;
  v_pickup_address text := NULLIF(btrim(p_order_payload->>'pickup_address'), '');
  v_delivery_address text := NULLIF(btrim(p_order_payload->>'delivery_address'), '');
  v_item_name text := NULLIF(btrim(p_order_payload->>'item_name'), '');
  v_service_type text;
  v_fee_payer text;
  v_payment_method text;
  v_payment_mode text;
  v_delivery_fee bigint;
  v_goods_value bigint;
  v_cod_amount bigint;
  v_receiver_amount bigint;
  v_paid_goods_deposit boolean;
  v_estimated_pickup_at timestamptz;
  v_estimated_delivery_at timestamptz;
BEGIN
  IF p_order_payload ? 'business_owner_id' AND NULLIF(p_order_payload->>'business_owner_id','')::uuid IS DISTINCT FROM v_business_owner THEN
    RAISE EXCEPTION 'BUSINESS_MEMBERSHIP_CHANGED' USING ERRCODE='42501';
  END IF;
  IF v_traffic_demo_key IS NOT NULL AND v_traffic_demo_key NOT IN ('peak', 'off_peak') THEN
    RAISE EXCEPTION 'TRAFFIC_DEMO_INVALID';
  END IF;
  IF p_customer_id IS NULL THEN RAISE EXCEPTION 'CUSTOMER_ID_REQUIRED'; END IF;
  IF p_order_payload IS NULL OR jsonb_typeof(p_order_payload) <> 'object' THEN
    RAISE EXCEPTION 'ORDER_PAYLOAD_INVALID';
  END IF;
  IF v_pickup_address IS NULL OR v_delivery_address IS NULL THEN
    RAISE EXCEPTION 'ORDER_ADDRESS_REQUIRED';
  END IF;
  IF p_payment_status NOT IN ('not_required', 'paid') THEN
    RAISE EXCEPTION 'ORDER_PAYMENT_STATUS_INVALID';
  END IF;

  PERFORM private.validate_business_order_quote(p_order_payload,v_policy);
  PERFORM private.validate_platform_fee_quote(p_order_payload,v_policy);
  BEGIN
    v_item_weight_kg := NULLIF(btrim(p_order_payload->>'item_weight_kg'), '')::numeric;
  EXCEPTION WHEN invalid_text_representation OR numeric_value_out_of_range THEN
    RAISE EXCEPTION 'ITEM_WEIGHT_INVALID' USING ERRCODE = '23514';
  END;
  IF v_item_weight_kg IS NOT NULL AND NOT (
    v_item_weight_kg > 0 AND v_item_weight_kg < 'Infinity'::numeric
    AND v_item_weight_kg = trunc(v_item_weight_kg, 3)
  ) THEN
    RAISE EXCEPTION 'ITEM_WEIGHT_INVALID' USING ERRCODE = '23514';
  END IF;

  BEGIN
    IF (p_order_payload->>'pickup_lat')::double precision IS NULL
       OR (p_order_payload->>'pickup_lng')::double precision IS NULL
       OR (p_order_payload->>'delivery_lat')::double precision IS NULL
       OR (p_order_payload->>'delivery_lng')::double precision IS NULL THEN
      RAISE EXCEPTION 'ORDER_COORDINATES_REQUIRED';
    END IF;
    v_delivery_fee := round((p_order_payload->>'delivery_fee')::numeric)::bigint;
    v_goods_value := round(COALESCE(
      NULLIF(p_order_payload->>'goods_value', '')::numeric, 0
    ))::bigint;
    v_cod_amount := round(COALESCE(
      NULLIF(p_order_payload->>'cod_collection_amount', '')::numeric, 0
    ))::bigint;
    v_estimated_pickup_at := NULLIF(
      p_order_payload->>'estimated_pickup_at', ''
    )::timestamptz;
    v_estimated_delivery_at := NULLIF(
      p_order_payload->>'estimated_delivery_at', ''
    )::timestamptz;
  EXCEPTION WHEN invalid_text_representation OR numeric_value_out_of_range THEN
    RAISE EXCEPTION 'ORDER_PAYLOAD_INVALID';
  END;

  IF v_delivery_fee IS NULL
     OR v_delivery_fee < 0 OR v_delivery_fee > 10000000
     OR v_goods_value < 0 OR v_goods_value > private.business_number(v_policy,'max_goods_value')
     OR v_cod_amount < 0 OR v_cod_amount > private.business_number(v_policy,'max_cod') THEN
    RAISE EXCEPTION 'ORDER_PRICE_INVALID';
  END IF;

  v_fee_payer := lower(COALESCE(
    NULLIF(btrim(p_order_payload->>'delivery_fee_payer'), ''), 'recipient'
  ));
  IF v_fee_payer NOT IN ('sender', 'recipient') THEN
    RAISE EXCEPTION 'DELIVERY_FEE_PAYER_INVALID';
  END IF;
  IF v_fee_payer = 'sender' AND p_payment_status <> 'paid' THEN
    RAISE EXCEPTION 'ORDER_PAYMENT_REQUIRED';
  END IF;
  IF v_fee_payer = 'recipient' AND p_payment_status <> 'not_required' THEN
    RAISE EXCEPTION 'ORDER_PAYMENT_NOT_REQUIRED';
  END IF;

  v_paid_goods_deposit := v_fee_payer = 'sender' AND v_cod_amount = 0
    AND p_order_payload->>'paid_goods_deposit_version' = '1';
  IF v_paid_goods_deposit AND (v_goods_value <= 0 OR v_goods_value > private.business_number(v_policy,'max_paid_goods_value')) THEN
    RAISE EXCEPTION 'PAID_GOODS_VALUE_REQUIRED';
  END IF;

  v_service_type := CASE
    WHEN p_order_payload->>'service_type' = 'bulky' THEN 'fragile'
    WHEN p_order_payload->>'service_type' IN (
      'standard', 'express', 'fragile', 'document'
    ) THEN p_order_payload->>'service_type'
    ELSE 'standard'
  END;
  v_payment_method := CASE WHEN v_fee_payer = 'sender' THEN 'vnpay' ELSE 'cash' END;
  v_payment_mode := CASE WHEN v_fee_payer = 'sender' THEN 'prepaid' ELSE 'cod' END;
  v_receiver_amount := v_cod_amount + CASE
    WHEN v_fee_payer = 'recipient' THEN v_delivery_fee ELSE 0 END;

  INSERT INTO public.orders (
    business_owner_id, created_by_user_id, business_policy, traffic_demo_key, customer_id, status, pickup_address, pickup_lat, pickup_lng,
    delivery_address, delivery_lat, delivery_lng, total_price, note,
    estimated_pickup_at, estimated_delivery_at, recipient_name,
    recipient_phone, delivery_fee, service_type, payment_method, item_name,
    item_category, item_description, item_image_url, item_weight_kg, cargo_details, payment_mode,
    delivery_fee_payer, payment_status, paid_at, goods_value,
    cod_collection_amount, platform_fee_rate_bps, platform_fee_amount,
    driver_net_earning, driver_advance_amount, receiver_collection_amount
  ) VALUES (
    v_business_owner, p_customer_id, v_policy, v_traffic_demo_key, p_customer_id, 'pending'::public.order_status,
    v_pickup_address,
    (p_order_payload->>'pickup_lat')::double precision,
    (p_order_payload->>'pickup_lng')::double precision,
    v_delivery_address,
    (p_order_payload->>'delivery_lat')::double precision,
    (p_order_payload->>'delivery_lng')::double precision,
    v_delivery_fee + v_cod_amount,
    NULLIF(btrim(p_order_payload->>'note'), ''),
    v_estimated_pickup_at, v_estimated_delivery_at,
    NULLIF(btrim(p_order_payload->>'recipient_name'), ''),
    NULLIF(btrim(p_order_payload->>'recipient_phone'), ''),
    v_delivery_fee, v_service_type, v_payment_method, v_item_name,
    NULLIF(btrim(p_order_payload->>'item_category'), ''),
    NULLIF(btrim(p_order_payload->>'item_description'), ''),
    NULLIF(btrim(p_order_payload->>'item_image_url'), ''),
    v_item_weight_kg, p_order_payload->'cargo_details', v_payment_mode, v_fee_payer, p_payment_status, p_paid_at,
    v_goods_value, v_cod_amount, 0, 0, v_delivery_fee,
    CASE WHEN v_paid_goods_deposit THEN v_goods_value ELSE v_cod_amount END,
    v_receiver_amount
  ) RETURNING * INTO v_order;

  IF v_item_name IS NOT NULL THEN
    INSERT INTO public.order_items (order_id, name, quantity, price)
    VALUES (v_order.id, v_item_name, 1, v_goods_value);
  END IF;

  INSERT INTO public.order_status_logs (
    order_id, status, title, description, logged_by
  ) VALUES (
    v_order.id, 'pending'::public.order_status, 'Đã tạo đơn',
    CASE WHEN v_fee_payer = 'sender'
      THEN 'Phí giao hàng đã được thanh toán qua VNPAY. Đơn đang chờ tài xế nhận.'
      ELSE 'Đơn hàng đã được ghi nhận và đang chờ tài xế nhận.' END,
    p_customer_id
  );

  RETURN v_order;
END;
$function$;

CREATE OR REPLACE FUNCTION private.create_customer_order_with_wallet_unchecked(p_order_payload jsonb, p_request_id uuid)
 RETURNS orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_customer_id uuid := auth.uid();
  v_wallet_owner uuid := COALESCE(private.lock_business_owner(auth.uid()),auth.uid());
  v_policy jsonb := private.order_fee_policy(auth.uid(),private.current_business_settings());
  v_order public.orders%ROWTYPE;
  v_existing public.customer_wallet_transactions%ROWTYPE;
  v_payload jsonb;
  v_key text;
  v_amount bigint;
  v_balance bigint;
BEGIN
  IF v_customer_id IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = v_customer_id AND role = 'customer') THEN
    RAISE EXCEPTION 'CUSTOMER_ROLE_REQUIRED';
  END IF;
  IF p_request_id IS NULL THEN RAISE EXCEPTION 'WALLET_REQUEST_ID_REQUIRED'; END IF;
  IF p_order_payload IS NULL OR jsonb_typeof(p_order_payload) <> 'object' THEN
    RAISE EXCEPTION 'ORDER_PAYLOAD_INVALID';
  END IF;
  IF p_order_payload->>'delivery_fee_payer' IS DISTINCT FROM 'sender'
    OR COALESCE((p_order_payload->>'cod_collection_amount')::numeric, 0) <> 0 THEN
    RAISE EXCEPTION 'WALLET_PAYMENT_NOT_REQUIRED';
  END IF;
  v_payload := (p_order_payload - ARRAY['customer_id', 'payment_method', 'payment_status',
      'paid_at', 'paid_goods_deposit_version']) || jsonb_build_object(
    'delivery_fee_payer', 'sender', 'cod_collection_amount', 0, 'paid_goods_deposit_version', 1);
  v_key := 'customer:' || v_customer_id::text || ':delivery-payment:' || p_request_id::text;

  -- All customer debits use this namespace. A lost response reuses the same key.
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('customer-wallet:' || v_wallet_owner::text, 0));
  SELECT * INTO v_existing FROM public.customer_wallet_transactions WHERE idempotency_key = v_key;
  IF FOUND THEN
    IF v_existing.metadata->'order_payload' IS DISTINCT FROM v_payload THEN
      RAISE EXCEPTION 'WALLET_REQUEST_PAYLOAD_MISMATCH';
    END IF;
    -- Do not lock this row while holding the wallet lock: cancellation locks order first.
    SELECT * INTO STRICT v_order FROM public.orders WHERE id = v_existing.order_id;
    RETURN v_order;
  END IF;
  IF p_order_payload ? 'business_owner_id' AND NULLIF(p_order_payload->>'business_owner_id','')::uuid IS DISTINCT FROM private.business_owner(v_customer_id) THEN
    RAISE EXCEPTION 'BUSINESS_MEMBERSHIP_CHANGED' USING ERRCODE='42501';
  END IF;
  v_amount := round((v_payload->>'delivery_fee')::numeric)::bigint;
  IF v_amount IS NULL OR v_amount < 5000 OR v_amount > 10000000 THEN
    RAISE EXCEPTION 'ORDER_PRICE_INVALID';
  END IF;
  v_amount := v_amount + private.customer_platform_fee(v_amount,v_policy);
  SELECT COALESCE(sum(available_delta), 0)::bigint INTO v_balance
  FROM public.customer_wallet_transactions WHERE customer_id = v_wallet_owner AND status = 'completed';
  IF v_balance < v_amount THEN RAISE EXCEPTION 'CUSTOMER_WALLET_INSUFFICIENT_BALANCE'; END IF;

  -- The trusted helper retains goods deposit, ETA, cargo and dispatch contracts.
  SELECT * INTO v_order FROM private.create_customer_order_with_policy(
    v_customer_id, v_payload, 'paid', clock_timestamp(),v_policy);
  INSERT INTO public.customer_wallet_transactions(customer_id, order_id, transaction_type,
    amount, available_delta, idempotency_key, metadata)
  VALUES(v_wallet_owner, v_order.id, 'delivery_fee_payment', v_amount, -v_amount, v_key,
    jsonb_build_object('order_payload', v_payload, 'tracking_code', v_order.tracking_code,
      'payment_state', 'reserved'));
  UPDATE public.orders SET payment_method = 'wallet' WHERE id = v_order.id RETURNING * INTO v_order;
  UPDATE public.order_status_logs SET description =
    'Phí giao hàng đã được trừ từ Ví Khách Hàng. Đơn đang chờ tài xế nhận.'
  WHERE order_id = v_order.id AND status = 'pending' AND title = 'Đã tạo đơn';
  RETURN v_order;
END;
$function$;

CREATE OR REPLACE FUNCTION private.create_customer_order_with_wallet(p_order_payload jsonb, p_request_id uuid, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE actor uuid := private.customer_wallet_pin_actor(); check_result jsonb;
  existing public.customer_wallet_transactions; result_order public.orders;
BEGIN
  IF p_request_id IS NULL THEN RAISE EXCEPTION 'WALLET_REQUEST_ID_REQUIRED'; END IF;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('customer-wallet:' || actor::text, 0));
  SELECT * INTO existing FROM public.customer_wallet_transactions
    WHERE idempotency_key = 'customer:' || actor::text || ':delivery-payment:' || p_request_id::text;
  IF NOT FOUND THEN
    check_result := private.check_customer_wallet_pin(actor, p_pin);
    IF NOT (check_result->>'ok')::boolean THEN RETURN check_result; END IF;
  END IF;
  BEGIN
    SELECT * INTO result_order FROM private.create_customer_order_with_wallet_unchecked(p_order_payload, p_request_id);
  EXCEPTION WHEN OTHERS THEN
    IF SQLSTATE = '22023' OR SQLERRM = 'CUSTOMER_WALLET_INSUFFICIENT_BALANCE' THEN
      IF private.business_owner(actor) IS NOT NULL THEN
        PERFORM private.business_event(private.business_owner(actor),'payment_failed',NULL,NULL,NULL,
          jsonb_build_object('request_id',p_request_id,'code',SQLERRM));
      END IF;
      RETURN jsonb_build_object('ok', false, 'error_kind', 'payment', 'code', SQLERRM, 'sqlstate', SQLSTATE);
    END IF;
    RAISE;
  END;
  RETURN jsonb_build_object('ok', true, 'order', to_jsonb(result_order));
END;
$function$;

CREATE OR REPLACE FUNCTION private.manage_customer_wallet_order_payment()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_payment public.customer_wallet_transactions%ROWTYPE;
  v_balance bigint;
  v_refund_key text;
BEGIN
  -- A client cannot relabel VNPAY as wallet or change wallet money/workflow.
  IF current_user NOT IN ('postgres', 'service_role', 'supabase_admin') THEN
    IF TG_OP = 'INSERT' AND NEW.payment_method = 'wallet' THEN
      RAISE EXCEPTION 'WALLET_PAYMENT_COMMAND_REQUIRED';
    ELSIF TG_OP = 'UPDATE' THEN
      IF NEW.payment_method IS DISTINCT FROM OLD.payment_method THEN
        RAISE EXCEPTION 'ORDER_PAYMENT_FIELDS_SERVER_MANAGED';
      END IF;
      IF OLD.payment_method = 'wallet' AND ROW(NEW.customer_id, NEW.delivery_fee,
        NEW.total_price, NEW.goods_value, NEW.cod_collection_amount, NEW.driver_advance_amount,
        NEW.driver_net_earning, NEW.receiver_collection_amount, NEW.platform_fee_amount,
        NEW.platform_fee_rate_bps, NEW.delivery_fee_payer, NEW.payment_mode, NEW.payment_status,
        NEW.paid_at, NEW.status, NEW.driver_id, NEW.actual_picked_up_at, NEW.actual_delivered_at,
        NEW.assignment_timed_out_at, NEW.assignment_expires_at)
        IS DISTINCT FROM ROW(OLD.customer_id, OLD.delivery_fee,
        OLD.total_price, OLD.goods_value, OLD.cod_collection_amount, OLD.driver_advance_amount,
        OLD.driver_net_earning, OLD.receiver_collection_amount, OLD.platform_fee_amount,
        OLD.platform_fee_rate_bps, OLD.delivery_fee_payer, OLD.payment_mode, OLD.payment_status,
        OLD.paid_at, OLD.status, OLD.driver_id, OLD.actual_picked_up_at, OLD.actual_delivered_at,
        OLD.assignment_timed_out_at, OLD.assignment_expires_at) THEN
        RAISE EXCEPTION 'WALLET_PAYMENT_COMMAND_REQUIRED';
      END IF;
    END IF;
  END IF;
  IF TG_OP <> 'UPDATE' OR OLD.payment_method IS DISTINCT FROM 'wallet' THEN RETURN NEW; END IF;
  IF NEW.payment_method <> 'wallet' OR NEW.customer_id IS DISTINCT FROM OLD.customer_id
    OR NEW.delivery_fee IS DISTINCT FROM OLD.delivery_fee THEN
    RAISE EXCEPTION 'WALLET_PAYMENT_SNAPSHOT_IMMUTABLE';
  END IF;

  IF ROW(NEW.status, NEW.assignment_timed_out_at)
    IS NOT DISTINCT FROM ROW(OLD.status, OLD.assignment_timed_out_at) THEN RETURN NEW; END IF;

  SELECT * INTO v_payment FROM public.customer_wallet_transactions
  WHERE order_id = OLD.id AND customer_id = COALESCE(OLD.business_owner_id,OLD.customer_id)
    AND transaction_type = 'delivery_fee_payment' AND status = 'completed'
  ORDER BY created_at DESC, id DESC LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'WALLET_PAYMENT_NOT_FOUND'; END IF;

  IF NEW.actual_picked_up_at IS NULL AND (
    NEW.status = 'cancelled' OR (NEW.driver_id IS NULL AND NEW.status IN ('pending', 'confirmed')
      AND NEW.assignment_timed_out_at IS NOT NULL)
  ) AND v_payment.metadata->>'payment_state' = 'reserved' THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('customer-wallet:' || COALESCE(OLD.business_owner_id,OLD.customer_id)::text, 0));
    v_refund_key := v_payment.idempotency_key || ':refund';
    INSERT INTO public.customer_wallet_transactions(customer_id, order_id, transaction_type,
      amount, available_delta, idempotency_key, metadata)
    VALUES(OLD.customer_id, OLD.id, 'delivery_fee_refund', v_payment.amount, v_payment.amount,
      v_refund_key, jsonb_build_object('payment_id', v_payment.id, 'tracking_code', NEW.tracking_code,
        'reason', CASE WHEN NEW.status = 'cancelled' THEN 'cancelled' ELSE 'assignment_timeout' END))
    ON CONFLICT (idempotency_key) DO NOTHING;
    UPDATE public.customer_wallet_transactions SET metadata = metadata ||
      jsonb_build_object('payment_state', 'refunded') WHERE id = v_payment.id;
    NEW.payment_status := 'refunded';
    INSERT INTO public.order_status_logs(order_id, status, title, description, logged_by)
    VALUES(OLD.id, NEW.status, 'Đã hoàn phí giao vào ví',
      'Phí giao hàng đã được hoàn về Ví Khách Hàng.', NULL);
  ELSIF OLD.assignment_timed_out_at IS NOT NULL AND NEW.assignment_timed_out_at IS NULL
    AND NEW.status IN ('pending', 'confirmed') AND OLD.payment_status = 'refunded' THEN
    -- Searching again is an explicit customer action; recharge atomically or fail.
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('customer-wallet:' || COALESCE(OLD.business_owner_id,OLD.customer_id)::text, 0));
    SELECT COALESCE(sum(available_delta), 0)::bigint INTO v_balance
    FROM public.customer_wallet_transactions WHERE customer_id = COALESCE(OLD.business_owner_id,OLD.customer_id) AND status = 'completed';
    IF v_balance < v_payment.amount THEN RAISE EXCEPTION 'CUSTOMER_WALLET_INSUFFICIENT_BALANCE'; END IF;
    INSERT INTO public.customer_wallet_transactions(customer_id, order_id, transaction_type,
      amount, available_delta, idempotency_key, metadata)
    VALUES(OLD.customer_id, OLD.id, 'delivery_fee_payment', v_payment.amount, -v_payment.amount,
      'order:' || OLD.id::text || ':delivery-payment:' || gen_random_uuid()::text,
      jsonb_build_object('tracking_code', NEW.tracking_code, 'payment_state', 'reserved',
        'reason', 'assignment_retry'));
    NEW.payment_status := 'paid';
    NEW.paid_at := clock_timestamp();
  ELSIF NEW.status IN ('delivered', 'returned') AND NEW.status IS DISTINCT FROM OLD.status THEN
    UPDATE public.customer_wallet_transactions SET metadata = metadata ||
      jsonb_build_object('payment_state', 'settled') WHERE id = v_payment.id;
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION private.manage_vnpay_fee_payment()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE amount bigint:=round(OLD.delivery_fee)::bigint+OLD.customer_platform_fee_amount; balance bigint;
BEGIN
 IF OLD.business_policy->>'platform_fee_version' IS DISTINCT FROM '1' OR OLD.payment_method<>'vnpay' THEN RETURN NEW; END IF;
 IF NEW.actual_picked_up_at IS NULL AND OLD.payment_status='paid' AND (
   NEW.status='cancelled' OR (NEW.driver_id IS NULL AND NEW.status IN ('pending','confirmed')
     AND NEW.assignment_timed_out_at IS NOT NULL)) THEN
   PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('customer-wallet:'||COALESCE(OLD.business_owner_id,OLD.customer_id)::text,0));
   INSERT INTO public.customer_wallet_transactions(customer_id,order_id,transaction_type,amount,available_delta,idempotency_key,metadata)
   VALUES(OLD.customer_id,OLD.id,'delivery_fee_refund',amount,amount,'order:'||OLD.id::text||':vnpay-refund',
     jsonb_build_object('reason','pre_pickup_refund','payment_method','vnpay','customer_platform_fee',OLD.customer_platform_fee_amount))
   ON CONFLICT(idempotency_key) DO NOTHING;
   UPDATE public.order_payment_sessions SET status='refunded',updated_at=clock_timestamp()
   WHERE order_id=OLD.id AND status='paid';
   NEW.payment_status:='refunded';
 ELSIF OLD.assignment_timed_out_at IS NOT NULL AND NEW.assignment_timed_out_at IS NULL
   AND NEW.status IN ('pending','confirmed') AND OLD.payment_status='refunded' THEN
   PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('customer-wallet:'||COALESCE(OLD.business_owner_id,OLD.customer_id)::text,0));
   SELECT COALESCE(sum(available_delta),0)::bigint INTO balance FROM public.customer_wallet_transactions
   WHERE customer_id=COALESCE(OLD.business_owner_id,OLD.customer_id) AND status='completed';
   IF balance<amount THEN RAISE EXCEPTION 'CUSTOMER_WALLET_INSUFFICIENT_BALANCE'; END IF;
   INSERT INTO public.customer_wallet_transactions(customer_id,order_id,transaction_type,amount,available_delta,idempotency_key,metadata)
   VALUES(OLD.customer_id,OLD.id,'delivery_fee_payment',amount,-amount,'order:'||OLD.id::text||':vnpay-retry-wallet',
     jsonb_build_object('payment_state','reserved','reason','assignment_retry','source','refunded_vnpay'));
   NEW.payment_method:='wallet'; NEW.payment_status:='paid'; NEW.paid_at:=clock_timestamp();
 END IF;
 RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION private.get_customer_business_report(p_customer_id uuid, p_start timestamp with time zone, p_end timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE actor uuid:=auth.uid(); profile jsonb; result jsonb;
BEGIN
  IF actor IS NULL OR NOT private.account_enabled(actor) THEN
    RAISE EXCEPTION 'AUTH_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF NOT EXISTS(SELECT 1 FROM public.users u WHERE u.id=actor AND
    (u.role IN('support','admin') OR(u.role='customer' AND actor=p_customer_id))) THEN
    RAISE EXCEPTION 'BUSINESS_REPORT_FORBIDDEN' USING ERRCODE='42501';
  END IF;
  IF p_start IS NULL OR p_end IS NULL OR p_start>=p_end OR p_end-p_start>interval '366 days' THEN
    RAISE EXCEPTION 'BUSINESS_REPORT_RANGE_INVALID' USING ERRCODE='22023';
  END IF;
  SELECT jsonb_build_object('id',id,'business_name',business_name,'business_address',business_address,
    'business_tax_code',business_tax_code) INTO profile FROM public.users
    WHERE id=p_customer_id AND role='customer' AND customer_type='business';
  IF profile IS NULL THEN RAISE EXCEPTION 'BUSINESS_PROFILE_REQUIRED' USING ERRCODE='42501'; END IF;
  WITH orders_in_period AS (
    SELECT o.id,o.tracking_code,o.status::text,o.delivery_fee_payer,o.payment_status,
      o.cod_collection_amount,o.delivery_fee,o.customer_platform_fee_amount,
      CASE o.status WHEN 'delivered' THEN o.actual_delivered_at
        WHEN 'returned' THEN r.returned_at WHEN 'cancelled' THEN o.cancelled_at END event_at,
      COALESCE(r.customer_return_charge,0) return_charge,r.fee_status return_fee_status
    FROM public.orders o LEFT JOIN public.order_returns r ON r.order_id=o.id AND r.status='returned'
    WHERE (o.business_owner_id=p_customer_id OR (o.business_owner_id IS NULL AND o.customer_id=p_customer_id)) AND
      (CASE o.status WHEN 'delivered' THEN o.actual_delivered_at
        WHEN 'returned' THEN r.returned_at WHEN 'cancelled' THEN o.cancelled_at END)>=p_start
      AND(CASE o.status WHEN 'delivered' THEN o.actual_delivered_at
        WHEN 'returned' THEN r.returned_at WHEN 'cancelled' THEN o.cancelled_at END)<p_end
    ORDER BY event_at,id LIMIT 5001
  ), movements AS (
    SELECT 'wallet:'||t.id::text id,t.order_id,o.tracking_code,
      t.transaction_type kind,t.available_delta amount,t.completed_at event_at,
      t.metadata->>'payment_state' payment_state
    FROM public.customer_wallet_transactions t LEFT JOIN public.orders o ON o.id=t.order_id
    WHERE t.customer_id=p_customer_id AND t.status='completed'
      AND t.completed_at>=p_start AND t.completed_at<p_end
    UNION ALL
    SELECT 'vnpay:'||s.id::text,s.order_id,o.tracking_code,'vnpay_payment',-s.amount,s.paid_at,s.status
    FROM public.order_payment_sessions s LEFT JOIN public.orders o ON o.id=s.order_id
    WHERE (s.business_owner_id=p_customer_id OR (s.business_owner_id IS NULL AND s.customer_id=p_customer_id)) AND s.provider='vnpay' AND s.paid_at IS NOT NULL
      AND s.status IN('paid','refunded','refund_required') AND s.paid_at>=p_start AND s.paid_at<p_end
  ), movement_page AS(SELECT * FROM movements ORDER BY event_at,id LIMIT 5001)
  SELECT jsonb_build_object('profile',profile,'start',p_start,'end',p_end,'generated_at',statement_timestamp(),
    'orders',COALESCE((SELECT jsonb_agg(to_jsonb(o) ORDER BY event_at,id) FROM orders_in_period o),'[]'::jsonb),
    'movements',COALESCE((SELECT jsonb_agg(to_jsonb(m) ORDER BY event_at,id) FROM movement_page m),'[]'::jsonb)) INTO result;
  IF jsonb_array_length(result->'orders')>5000 OR jsonb_array_length(result->'movements')>5000 THEN
    RAISE EXCEPTION 'BUSINESS_REPORT_TOO_LARGE' USING ERRCODE='54000';
  END IF;
  RETURN result;
END;
$function$;


CREATE OR REPLACE FUNCTION public.complete_customer_order_payment(p_txn_ref text, p_vnp_transaction_no text, p_success boolean, p_response_code text)
 RETURNS TABLE(session_id uuid, order_id uuid, tracking_code text, status text, activated boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.order_payment_sessions%ROWTYPE;
  v_order public.orders%ROWTYPE;
  v_owner uuid;
  v_membership_changed boolean := false;
BEGIN
  SELECT * INTO v_session
  FROM public.order_payment_sessions session
  WHERE session.provider = 'vnpay'
    AND session.provider_txn_ref = btrim(p_txn_ref)
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'PAYMENT_SESSION_NOT_FOUND'; END IF;

  -- Serialize callback activation against membership revocation. A completed
  -- bank payment must be credited to its original wallet if context changed.
  IF p_success IS TRUE AND v_session.status='pending' THEN
    BEGIN
      v_owner := private.lock_business_owner(v_session.customer_id);
      v_membership_changed := v_owner IS DISTINCT FROM v_session.business_owner_id
        OR NOT private.account_enabled(v_session.customer_id);
    EXCEPTION WHEN raise_exception THEN
      IF SQLERRM='BUSINESS_OWNER_UNAVAILABLE' THEN v_membership_changed:=true; ELSE RAISE; END IF;
    END;
    IF v_membership_changed THEN v_session.expires_at := clock_timestamp(); END IF;
  END IF;

  -- A signed successful callback after expiry/failure is still real money.
  -- Credit the existing customer wallet without activating an expired order.
  IF p_success IS TRUE AND v_session.status IN ('pending','expired','failed')
     AND v_session.order_payload->'_business_policy'->>'platform_fee_version'='1'
     AND (v_session.expires_at<=clock_timestamp() OR v_session.status<>'pending') THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('customer-wallet:'||COALESCE(v_session.business_owner_id,v_session.customer_id)::text,0));
    INSERT INTO public.customer_wallet_transactions(customer_id,payment_session_id,
      transaction_type,amount,available_delta,idempotency_key,metadata)
    VALUES(v_session.customer_id,v_session.id,'delivery_fee_refund',v_session.amount,v_session.amount,
      'payment-session:'||v_session.id::text||':late-refund',
      jsonb_build_object('reason','late_vnpay_payment','provider_txn_ref',v_session.provider_txn_ref))
    ON CONFLICT(idempotency_key) DO NOTHING;
    UPDATE public.order_payment_sessions SET status='refunded',
      provider_transaction_no=NULLIF(btrim(p_vnp_transaction_no),''),
      provider_response_code=NULLIF(btrim(p_response_code),''),
      paid_at=clock_timestamp(),updated_at=clock_timestamp()
    WHERE id=v_session.id;
    RETURN QUERY SELECT v_session.id,NULL::uuid,NULL::text,'refunded'::text,false;
    RETURN;
  END IF;

  IF v_session.status = 'paid' THEN
    SELECT * INTO v_order FROM public.orders WHERE id = v_session.order_id;
    RETURN QUERY SELECT v_session.id, v_session.order_id,
      v_order.tracking_code, v_session.status, false;
    RETURN;
  END IF;
  IF v_session.status <> 'pending' THEN
    RETURN QUERY SELECT v_session.id, v_session.order_id,
      NULL::text, v_session.status, false;
    RETURN;
  END IF;

  IF p_success IS DISTINCT FROM true THEN
    UPDATE public.order_payment_sessions session
    SET status = 'failed',
      provider_transaction_no = NULLIF(btrim(p_vnp_transaction_no), ''),
      provider_response_code = NULLIF(btrim(p_response_code), ''),
      updated_at = clock_timestamp()
    WHERE session.id = v_session.id
    RETURNING * INTO v_session;
    RETURN QUERY SELECT v_session.id, NULL::uuid, NULL::text,
      v_session.status, false;
    RETURN;
  END IF;

  IF v_session.expires_at <= clock_timestamp() THEN
    UPDATE public.order_payment_sessions session
    SET status = 'refund_required',
      provider_transaction_no = NULLIF(btrim(p_vnp_transaction_no), ''),
      provider_response_code = NULLIF(btrim(p_response_code), ''),
      paid_at = clock_timestamp(), updated_at = clock_timestamp()
    WHERE session.id = v_session.id
    RETURNING * INTO v_session;
    RETURN QUERY SELECT v_session.id, NULL::uuid, NULL::text,
      v_session.status, false;
    RETURN;
  END IF;

  SELECT * INTO v_order
  FROM private.create_customer_order_with_policy(
    v_session.customer_id, v_session.order_payload, 'paid', clock_timestamp(),
    COALESCE(v_session.order_payload->'_business_policy',private.legacy_business_settings())
  );

  UPDATE public.order_payment_sessions session
  SET status = 'paid', order_id = v_order.id,
    provider_transaction_no = NULLIF(btrim(p_vnp_transaction_no), ''),
    provider_response_code = NULLIF(btrim(p_response_code), ''),
    paid_at = clock_timestamp(), updated_at = clock_timestamp()
  WHERE session.id = v_session.id
  RETURNING * INTO v_session;

  RETURN QUERY SELECT v_session.id, v_order.id, v_order.tracking_code,
    v_session.status, true;
END;
$function$;

-- Prevent self-service classification from bypassing workspace ownership.
CREATE FUNCTION private.guard_business_classification() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
BEGIN
 IF NEW.customer_type IS DISTINCT FROM OLD.customer_type AND EXISTS (
  SELECT 1 FROM public.business_memberships WHERE
   (member_id=OLD.id AND status='active') OR (owner_id=OLD.id AND status IN ('pending','active'))
 ) THEN RAISE EXCEPTION 'BUSINESS_MEMBERSHIP_CLASSIFICATION_LOCKED' USING ERRCODE='42501'; END IF;
 RETURN NEW;
END; $fn$;
CREATE TRIGGER users_business_classification_guard BEFORE UPDATE OF customer_type ON public.users FOR EACH ROW EXECUTE FUNCTION private.guard_business_classification();
REVOKE ALL ON FUNCTION private.guard_business_classification() FROM PUBLIC,anon,authenticated,service_role;

CREATE FUNCTION private.audit_business_order() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
BEGIN
 IF NEW.business_owner_id IS NOT NULL THEN
  PERFORM private.business_event(NEW.business_owner_id,'order_created',NULL,NEW.id,NULL,
    jsonb_build_object('created_by_user_id',NEW.created_by_user_id,'payment_method',NEW.payment_method,
      'cod_collection_amount',NEW.cod_collection_amount,'delivery_fee',NEW.delivery_fee));
 END IF;
 RETURN NEW;
END; $fn$;
CREATE TRIGGER orders_business_audit AFTER INSERT ON public.orders FOR EACH ROW EXECUTE FUNCTION private.audit_business_order();
REVOKE ALL ON FUNCTION private.audit_business_order() FROM PUBLIC,anon,authenticated,service_role;
