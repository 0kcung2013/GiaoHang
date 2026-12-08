-- One recovery decision per order, independent of review and incident queues.
CREATE TABLE public.driver_goods_recoveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL UNIQUE REFERENCES public.orders(id),
  driver_id uuid NOT NULL REFERENCES public.users(id),
  created_by uuid NOT NULL REFERENCES public.users(id),
  tracking_code text NOT NULL,
  driver_name text NOT NULL,
  occurred_at timestamptz NOT NULL,
  category text NOT NULL CHECK (category IN ('damaged','missing','appropriation')),
  reason text NOT NULL CHECK (length(btrim(reason)) BETWEEN 1 AND 2000),
  loss_amount bigint NOT NULL CHECK (loss_amount BETWEEN 1 AND 999999999999),
  gross_amount bigint GENERATED ALWAYS AS
    (loss_amount + CASE WHEN category='appropriation' THEN (loss_amount+1)/2 ELSE 0 END) STORED,
  covered_amount bigint NOT NULL DEFAULT 0 CHECK (covered_amount BETWEEN 0 AND loss_amount),
  amount_due bigint NOT NULL DEFAULT 0 CHECK (amount_due>=0),
  amount_collected bigint NOT NULL DEFAULT 0 CHECK (amount_collected BETWEEN 0 AND amount_due),
  amount_refunded bigint NOT NULL DEFAULT 0 CHECK (amount_refunded>=0),
  points integer NOT NULL CHECK (points BETWEEN 0 AND 100),
  measure text NOT NULL CHECK (measure IN ('reminder','warning','lock')),
  lock_days integer NOT NULL CHECK (lock_days BETWEEN 0 AND 30 AND ((measure='lock')=(lock_days>0))),
  locked_until timestamptz,
  remaining_lock_seconds integer NOT NULL DEFAULT 0 CHECK (remaining_lock_seconds>=0),
  approved_at timestamptz,
  approved_by uuid REFERENCES public.users(id),
  appeal_state text CHECK (appeal_state IN ('pending','withdrawn','upheld','reduced','revoked')),
  appeal_reason text,
  appeal_result text,
  appeal_at timestamptz,
  appeal_proofs uuid[] NOT NULL DEFAULT '{}',
  driver_ticket_id uuid REFERENCES public.support_tickets(id),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  version integer NOT NULL DEFAULT 0
);
CREATE INDEX driver_goods_recoveries_driver_idx ON public.driver_goods_recoveries(driver_id,occurred_at DESC);
CREATE INDEX driver_goods_recoveries_queue_idx ON public.driver_goods_recoveries(updated_at DESC,id);
CREATE INDEX driver_goods_recoveries_lock_idx ON public.driver_goods_recoveries(driver_id,locked_until)
  WHERE locked_until IS NOT NULL;
CREATE TABLE private.driver_goods_recovery_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  recovery_id uuid NOT NULL REFERENCES public.driver_goods_recoveries(id),
  actor_id uuid NOT NULL REFERENCES public.users(id),
  action text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  detail jsonb NOT NULL
);
CREATE INDEX driver_goods_recovery_events_case_idx ON private.driver_goods_recovery_events(recovery_id,id DESC);
ALTER TABLE private.driver_goods_recovery_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.driver_goods_recovery_events FROM PUBLIC,anon,authenticated;
ALTER TABLE public.driver_goods_recoveries ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.driver_goods_recoveries FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.driver_goods_recoveries TO authenticated;
CREATE POLICY driver_goods_recovery_read ON public.driver_goods_recoveries TO authenticated USING (
  (driver_id=(SELECT auth.uid()) AND approved_at IS NOT NULL)
  OR EXISTS (SELECT 1 FROM public.users u WHERE u.id=(SELECT auth.uid()) AND u.role IN ('support','admin'))
);
ALTER PUBLICATION supabase_realtime ADD TABLE public.driver_goods_recoveries;
ALTER TABLE public.notifications ADD COLUMN goods_recovery_id uuid REFERENCES public.driver_goods_recoveries(id);
CREATE INDEX notifications_goods_recovery_idx ON public.notifications(goods_recovery_id) WHERE goods_recovery_id IS NOT NULL;

ALTER TABLE public.driver_wallet_transactions DROP CONSTRAINT driver_wallet_transactions_transaction_type_check;
ALTER TABLE public.driver_wallet_transactions ADD CONSTRAINT driver_wallet_transactions_transaction_type_check CHECK(transaction_type IN
 ('vnpay_topup','cod_hold','cod_release','cod_advance_capture','platform_fee_capture','customer_platform_fee_capture',
  'prepaid_earning','cod_settlement','return_delivery_earning','return_earning','review_goods_charge','review_goods_reversal',
  'goods_recovery_charge','goods_recovery_refund'));

CREATE FUNCTION private.goods_recovery_locked(p_driver uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
  SELECT EXISTS (SELECT 1 FROM public.driver_goods_recoveries c
    WHERE c.driver_id=p_driver AND c.locked_until>statement_timestamp())
$$;
REVOKE ALL ON FUNCTION private.goods_recovery_locked(uuid) FROM PUBLIC,anon,authenticated;

CREATE FUNCTION private.guard_goods_recovery_assignment()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
  IF NEW.driver_id IS NOT NULL AND (TG_OP='INSERT' OR NEW.driver_id IS DISTINCT FROM OLD.driver_id) THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('driver-assignment:' || NEW.driver_id::text,0));
    IF private.goods_recovery_locked(NEW.driver_id) THEN
      RAISE EXCEPTION 'DRIVER_ACCEPTANCE_LOCKED' USING ERRCODE='42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.guard_goods_recovery_assignment() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER orders_06_guard_goods_recovery_assignment BEFORE INSERT OR UPDATE OF driver_id ON public.orders
  FOR EACH ROW EXECUTE FUNCTION private.guard_goods_recovery_assignment();

-- Picked-up parcels can be attributed to a previous custodian with a pickup proof.
CREATE FUNCTION private.goods_recovery_custodians(p_order uuid)
RETURNS TABLE(id uuid, name text) LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT u.id,coalesce(nullif(btrim(u.full_name),''),'Tài xế') FROM public.users u
  WHERE u.role='driver' AND u.id IN (
    SELECT o.driver_id FROM public.orders o WHERE o.id=p_order AND o.actual_picked_up_at IS NOT NULL
    UNION
    SELECT p.driver_id FROM public.order_delivery_proofs p WHERE p.order_id=p_order
      AND p.stage IN ('pickup','pickup_2','pickup_3','pickup_4','pickup_5')
  ) ORDER BY 2,1
$$;

CREATE FUNCTION public.get_goods_recovery_context(p_order uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE actor uuid := private.require_risk_staff();
BEGIN
  RETURN (SELECT jsonb_build_object('tracking_code',o.tracking_code,'goods_value',o.goods_value,
    'created_at',o.created_at,'pickup_at',o.actual_picked_up_at,
    'settlement_final',o.status IN ('delivered','returned','cancelled'),
    'actor',actor,'admin',EXISTS(SELECT 1 FROM public.users u WHERE u.id=actor AND u.role='admin'),
    'custodians',(SELECT coalesce(jsonb_agg(to_jsonb(d)),'[]') FROM private.goods_recovery_custodians(o.id) d),
    'case',to_jsonb(c),
    'wallet',CASE WHEN c.id IS NOT NULL AND c.approved_at IS NULL
      THEN private.review_wallet_preview(o.id,c.driver_id) END,
    'active_points',CASE WHEN c.id IS NOT NULL THEN private.goods_recovery_points(c.driver_id,c.id) END,
    'events',(SELECT coalesce(jsonb_agg(to_jsonb(e) ORDER BY e.id DESC),'[]') FROM (
      SELECT log.id,log.action,log.created_at,log.detail,u.full_name AS actor_name
      FROM private.driver_goods_recovery_events log JOIN public.users u ON u.id=log.actor_id
      WHERE log.recovery_id=c.id ORDER BY log.id DESC LIMIT 30
    ) e))
    FROM public.orders o LEFT JOIN public.driver_goods_recoveries c ON c.order_id=o.id WHERE o.id=p_order);
END;
$$;

CREATE FUNCTION private.goods_recovery_points(p_driver uuid,p_exclude uuid DEFAULT NULL)
RETURNS integer LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT (coalesce((SELECT sum(c.points) FROM public.driver_goods_recoveries c
    WHERE c.driver_id=p_driver AND c.approved_at IS NOT NULL
    AND c.id IS DISTINCT FROM p_exclude AND c.appeal_state IS DISTINCT FROM 'pending'
    AND c.appeal_state IS DISTINCT FROM 'revoked' AND c.occurred_at+interval '336 hours'>statement_timestamp()),0)
  + coalesce((SELECT sum(c.points) FROM private.review_cases c JOIN public.reviews r ON r.id=c.review_id
    WHERE r.reviewee_id=p_driver AND r.direction='customer_to_driver' AND r.rating BETWEEN 1 AND 3
    AND c.outcome='confirmed' AND c.revoked_at IS NULL AND c.occurred_at+interval '336 hours'>statement_timestamp()),0))::integer
$$;

CREATE FUNCTION public.get_goods_recovery_driver_points(p_order uuid,p_driver uuid)
RETURNS integer LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE actor uuid := private.require_risk_staff();
BEGIN
  IF NOT EXISTS (SELECT 1 FROM private.goods_recovery_custodians(p_order) d WHERE d.id=p_driver) THEN
    RAISE EXCEPTION 'RECOVERY_DRIVER_INVALID' USING ERRCODE='22023';
  END IF;
  RETURN private.goods_recovery_points(p_driver);
END;
$$;

CREATE FUNCTION private.notify_goods_recovery(p_case public.driver_goods_recoveries,p_user uuid,p_title text,p_body text)
RETURNS void LANGUAGE sql SET search_path='' AS $$
  INSERT INTO public.notifications(user_id,title,body,type,order_id,goods_recovery_id)
  VALUES(p_user,p_title,p_body,'system',p_case.order_id,p_case.id)
$$;

-- Serialize review-based and direct goods recovery on the same order.
CREATE FUNCTION private.guard_review_goods_overlap()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE delivery uuid;
BEGIN
  IF NEW.loss_amount>0 AND NEW.revoked_at IS NULL AND OLD.loss_amount=0 THEN
    SELECT order_id INTO STRICT delivery FROM public.reviews WHERE id=NEW.review_id;
    PERFORM 1 FROM public.orders WHERE id=delivery FOR UPDATE;
    IF EXISTS (SELECT 1 FROM public.driver_goods_recoveries c WHERE c.order_id=delivery
      AND c.approved_at IS NOT NULL AND c.appeal_state IS DISTINCT FROM 'revoked') THEN
      RAISE EXCEPTION 'RECOVERY_ALREADY_RECORDED' USING ERRCODE='23505';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.guard_review_goods_overlap() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER review_cases_guard_goods_overlap BEFORE UPDATE OF loss_amount ON private.review_cases
  FOR EACH ROW EXECUTE FUNCTION private.guard_review_goods_overlap();

CREATE FUNCTION public.save_goods_recovery(
  p_order uuid,p_driver uuid,p_occurred timestamptz,p_category text,p_reason text,
  p_loss bigint,p_points integer,p_measure text,p_days integer,p_version integer DEFAULT NULL
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE
  actor uuid := private.require_risk_staff();
  delivery public.orders%ROWTYPE;
  item public.driver_goods_recoveries%ROWTYPE;
  custodian text;
  previous jsonb;
BEGIN
  SELECT * INTO STRICT delivery FROM public.orders WHERE id=p_order FOR UPDATE;
  SELECT * INTO item FROM public.driver_goods_recoveries WHERE order_id=p_order FOR UPDATE;
  IF item.version IS DISTINCT FROM p_version OR item.approved_at IS NOT NULL
    OR (item.id IS NOT NULL AND item.created_by<>actor AND NOT EXISTS(
      SELECT 1 FROM public.users WHERE id=actor AND role='admin')) THEN
    RAISE EXCEPTION 'RECOVERY_CHANGED' USING ERRCODE='40001';
  END IF;
  SELECT name INTO custodian FROM private.goods_recovery_custodians(p_order) WHERE id=p_driver;
  IF custodian IS NULL OR (item.driver_ticket_id IS NOT NULL AND item.driver_id<>p_driver) THEN
    RAISE EXCEPTION 'RECOVERY_DRIVER_INVALID' USING ERRCODE='22023';
  END IF;
  IF p_occurred IS NULL OR p_occurred NOT BETWEEN delivery.created_at AND clock_timestamp()
    OR p_loss IS NULL OR p_loss NOT BETWEEN 1 AND 999999999999
    OR (delivery.goods_value>0 AND p_loss>delivery.goods_value) THEN
    RAISE EXCEPTION 'RECOVERY_LOSS_INVALID' USING ERRCODE='22023';
  END IF;
  previous := to_jsonb(item);
  INSERT INTO public.driver_goods_recoveries(order_id,driver_id,created_by,tracking_code,driver_name,
    occurred_at,category,reason,loss_amount,points,measure,lock_days)
  VALUES(p_order,p_driver,actor,delivery.tracking_code,custodian,p_occurred,p_category,btrim(p_reason),
    p_loss,p_points,p_measure,p_days)
  ON CONFLICT (order_id) DO UPDATE SET driver_id=excluded.driver_id,driver_name=excluded.driver_name,
    occurred_at=excluded.occurred_at,category=excluded.category,reason=excluded.reason,
    loss_amount=excluded.loss_amount,points=excluded.points,measure=excluded.measure,lock_days=excluded.lock_days,
    version=driver_goods_recoveries.version+1,updated_at=clock_timestamp()
  RETURNING * INTO item;
  INSERT INTO private.driver_goods_recovery_events(recovery_id,actor_id,action,detail)
  VALUES(item.id,actor,'proposed',jsonb_build_object('before',previous,'after',to_jsonb(item)));
END;
$$;

CREATE FUNCTION public.change_goods_recovery(
  p_order uuid,p_version integer,p_action text,p_reason text DEFAULT NULL,p_proofs uuid[] DEFAULT '{}',
  p_due bigint DEFAULT NULL,p_points integer DEFAULT NULL,p_days integer DEFAULT NULL
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  actor_role text;
  item public.driver_goods_recoveries%ROWTYPE;
  previous jsonb;
  event_at timestamptz;
  note text := nullif(btrim(p_reason),'');
  proofs uuid[] := coalesce(p_proofs,'{}');
  delta bigint := 0;
  covered bigint;
  ledger jsonb;
  ticket uuid;
  title text;
  target uuid;
BEGIN
  SELECT role::text INTO actor_role FROM public.users WHERE id=actor;
  IF actor_role IS NULL OR actor_role NOT IN ('driver','support','admin') OR p_action IS NULL
    OR (actor_role='driver' AND p_action NOT IN ('appeal','withdraw')) THEN
    RAISE EXCEPTION 'RECOVERY_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  PERFORM 1 FROM public.orders WHERE id=p_order FOR UPDATE;
  SELECT * INTO item FROM public.driver_goods_recoveries WHERE order_id=p_order FOR UPDATE;
  IF NOT FOUND OR (actor_role='driver' AND (item.driver_id<>actor OR item.approved_at IS NULL)) THEN
    RAISE EXCEPTION 'RECOVERY_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  IF item.version IS DISTINCT FROM p_version THEN
    RAISE EXCEPTION 'RECOVERY_CHANGED' USING ERRCODE='40001';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('driver-assignment:'||item.driver_id::text,0));
  event_at := clock_timestamp();
  previous := to_jsonb(item);
  target := item.driver_id;

  CASE
    WHEN p_action='contact' AND (actor_role='admin' OR (actor_role='support' AND item.created_by=actor))
      AND item.approved_at IS NULL AND item.driver_ticket_id IS NULL THEN
      INSERT INTO public.support_tickets(order_id,requester_id,created_by,assigned_to,subject,message)
      VALUES(item.order_id,item.driver_id,actor,item.created_by,'Đối chiếu sự cố hàng hóa',
        'CSKH cần đối chiếu tình trạng hàng hóa. Bạn có thể gửi giải trình và bằng chứng tại đây.')
      RETURNING id INTO item.driver_ticket_id;
    WHEN p_action='approve' AND actor_role='admin' AND item.approved_at IS NULL THEN
      IF NOT EXISTS (SELECT 1 FROM public.orders o WHERE o.id=p_order
        AND o.status IN ('delivered','returned','cancelled')) THEN
        RAISE EXCEPTION 'RECOVERY_SETTLEMENT_OPEN' USING ERRCODE='22023';
      END IF;
      IF NOT EXISTS(SELECT 1 FROM private.goods_recovery_custodians(p_order) d WHERE d.id=item.driver_id) THEN
        RAISE EXCEPTION 'RECOVERY_DRIVER_INVALID' USING ERRCODE='22023';
      END IF;
      IF EXISTS(SELECT 1 FROM private.review_cases c JOIN public.reviews r ON r.id=c.review_id
        WHERE r.order_id=p_order AND c.loss_amount>0 AND c.revoked_at IS NULL) THEN
        RAISE EXCEPTION 'RECOVERY_ALREADY_RECORDED' USING ERRCODE='23505';
      END IF;
      IF item.lock_days>0 AND item.occurred_at+interval '336 hours'<=event_at THEN
        RAISE EXCEPTION 'RECOVERY_POINTS_EXPIRED' USING ERRCODE='22023';
      END IF;
      PERFORM pg_advisory_xact_lock(hashtextextended(item.driver_id::text,0));
      ledger := private.review_wallet_preview(p_order,item.driver_id);
      IF (ledger->>'held')::bigint>0 THEN
        RAISE EXCEPTION 'RECOVERY_SETTLEMENT_OPEN' USING ERRCODE='22023';
      END IF;
      covered := (ledger->>'credited')::bigint;
      item.covered_amount := least(item.loss_amount,greatest(covered,0));
      item.amount_due := item.gross_amount-item.covered_amount;
      item.approved_at := event_at;
      item.approved_by := actor;
      IF item.lock_days>0 THEN
        item.locked_until := event_at+item.lock_days*interval '24 hours';
      END IF;
      title := 'Đã duyệt truy thu hàng hóa';
    WHEN p_action='collect' AND actor_role='admin' AND item.approved_at IS NOT NULL
      AND item.appeal_state IS DISTINCT FROM 'pending' AND item.appeal_state IS DISTINCT FROM 'revoked'
      AND item.amount_due>item.amount_collected THEN
      PERFORM pg_advisory_xact_lock(hashtextextended(item.driver_id::text,0));
      title := 'Đã thu thêm từ ví tài xế';
    WHEN p_action='appeal' AND actor_role='driver' AND item.appeal_state IS NULL
      AND event_at<item.approved_at+interval '168 hours' THEN
      IF note IS NULL OR length(note)>2000 OR cardinality(proofs)>3 OR EXISTS (
        SELECT 1 FROM unnest(proofs) selected(id) WHERE NOT EXISTS (
          SELECT 1 FROM public.order_delivery_proofs p
          WHERE p.id=selected.id AND p.order_id=p_order AND p.driver_id=actor)) THEN
        RAISE EXCEPTION 'RECOVERY_APPEAL_INVALID' USING ERRCODE='22023';
      END IF;
      ticket := item.driver_ticket_id;
      IF ticket IS NULL OR EXISTS(SELECT 1 FROM public.support_tickets
        WHERE id=ticket AND status IN ('resolved','closed')) THEN
        INSERT INTO public.support_tickets(order_id,requester_id,created_by,assigned_to,subject,message)
        VALUES(p_order,actor,actor,item.created_by,'Kháng cáo truy thu hàng hóa',note)
        RETURNING id INTO item.driver_ticket_id;
      END IF;
      item.appeal_state := 'pending';
      item.appeal_at := event_at;
      item.appeal_reason := note;
      item.appeal_proofs := proofs;
      item.remaining_lock_seconds := greatest(0,ceil(extract(epoch FROM (item.locked_until-event_at)))::integer);
      item.locked_until := NULL;
      target := item.created_by;
      title := 'Có kháng cáo truy thu';
    WHEN p_action='withdraw' AND actor_role='driver' AND item.appeal_state='pending' THEN
      item.appeal_state := 'withdrawn';
      target := item.created_by;
      title := 'Tài xế đã rút kháng cáo';
    WHEN actor_role='admin' AND item.approved_at IS NOT NULL
      AND ((p_action IN ('upheld','reduced') AND item.appeal_state='pending')
        OR (p_action='revoked' AND item.appeal_state IS DISTINCT FROM 'revoked'))
      AND note IS NOT NULL AND length(note)<=2000 THEN
      item.appeal_state := p_action;
      item.appeal_result := note;
      IF p_action='reduced' THEN
        IF p_due IS NULL OR p_due NOT BETWEEN 0 AND item.amount_due
          OR p_points IS NULL OR p_points NOT BETWEEN 0 AND item.points
          OR p_days IS NULL OR p_days NOT BETWEEN 0 AND item.lock_days
          OR (p_due,p_points,p_days) IS NOT DISTINCT FROM (item.amount_due,item.points,item.lock_days) THEN
          RAISE EXCEPTION 'RECOVERY_REDUCTION_INVALID' USING ERRCODE='22023';
        END IF;
        item.amount_due := p_due;
        item.points := p_points;
        item.remaining_lock_seconds := greatest(0,item.remaining_lock_seconds-(item.lock_days-p_days)*86400);
        item.lock_days := p_days;
        IF p_days=0 AND item.measure='lock' THEN item.measure:='warning'; END IF;
      ELSIF p_action='revoked' THEN
        item.amount_due := 0;
        item.points := 0;
        item.locked_until := NULL;
        item.remaining_lock_seconds := 0;
      END IF;
      delta := -greatest(item.amount_collected-item.amount_due,0);
      title := CASE WHEN p_action='revoked' THEN 'Đã hủy quyết định truy thu'
        ELSE 'Đã có kết quả kháng cáo truy thu' END;
    ELSE
      RAISE EXCEPTION 'RECOVERY_NOT_ALLOWED' USING ERRCODE='42501';
  END CASE;

  IF p_action IN ('upheld','reduced','withdraw') THEN
    IF item.remaining_lock_seconds>0 THEN
      item.locked_until := event_at+make_interval(secs=>item.remaining_lock_seconds);
    END IF;
    item.remaining_lock_seconds := 0;
  END IF;
  IF p_action IN ('approve','collect') THEN
    delta := least(item.amount_due-item.amount_collected,greatest(0,
      (private.review_wallet_preview(p_order,item.driver_id)->>'balance')::bigint));
    IF p_action='collect' AND delta=0 THEN
      RAISE EXCEPTION 'RECOVERY_BALANCE_EMPTY' USING ERRCODE='22023';
    END IF;
  END IF;
  IF delta<>0 THEN
    PERFORM pg_advisory_xact_lock(hashtextextended(item.driver_id::text,0));
    INSERT INTO public.driver_wallet_transactions(driver_id,order_id,transaction_type,amount,
      available_delta,idempotency_key,metadata,completed_at)
    VALUES(item.driver_id,p_order,CASE WHEN delta>0 THEN 'goods_recovery_charge' ELSE 'goods_recovery_refund' END,
      abs(delta),-delta,'goods_recovery:'||item.id||':'||item.version,
      jsonb_build_object('goods_recovery_id',item.id,'actor_id',actor,'action',p_action),event_at);
    item.amount_collected := item.amount_collected+delta;
    item.amount_refunded := item.amount_refunded+greatest(-delta,0);
  END IF;
  UPDATE public.driver_goods_recoveries SET approved_at=item.approved_at,approved_by=item.approved_by,
    covered_amount=item.covered_amount,amount_due=item.amount_due,amount_collected=item.amount_collected,
    amount_refunded=item.amount_refunded,
    points=item.points,measure=item.measure,lock_days=item.lock_days,locked_until=item.locked_until,
    remaining_lock_seconds=item.remaining_lock_seconds,appeal_state=item.appeal_state,appeal_reason=item.appeal_reason,
    appeal_result=item.appeal_result,appeal_proofs=item.appeal_proofs,appeal_at=item.appeal_at,
    driver_ticket_id=item.driver_ticket_id,version=version+1,updated_at=event_at WHERE id=item.id
  RETURNING * INTO item;
  INSERT INTO private.driver_goods_recovery_events(recovery_id,actor_id,action,detail,created_at)
  VALUES(item.id,actor,p_action,jsonb_build_object('before',previous,'after',to_jsonb(item),'wallet_delta',-delta),event_at);
  IF title IS NOT NULL THEN
    PERFORM private.notify_goods_recovery(item,target,title,
      CASE WHEN p_action IN ('appeal','withdraw') THEN 'Đơn '||item.tracking_code||' · Mở hồ sơ để xem trạng thái.'
        ELSE format('Đơn %s · Đã trừ %s đ · Còn phải thu %s đ · %s điểm. Mở hồ sơ để xem biện pháp và lý do.',
          item.tracking_code,
          replace(to_char(item.amount_collected,'FM999,999,999,999,990'),',','.'),
          replace(to_char(item.amount_due-item.amount_collected,'FM999,999,999,999,990'),',','.'),item.points) END);
    IF p_action IN ('upheld','reduced','revoked') AND item.created_by<>actor THEN
      PERFORM private.notify_goods_recovery(item,item.created_by,title,'Đơn '||item.tracking_code);
    END IF;
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.list_my_review_violations(p_review uuid DEFAULT NULL,p_offset integer DEFAULT 0)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE actor uuid := (SELECT auth.uid());
BEGIN
  IF actor IS NULL OR NOT EXISTS (SELECT 1 FROM public.users WHERE id=actor AND role='driver') THEN
    RAISE EXCEPTION 'REVIEW_DRIVER_REQUIRED' USING ERRCODE='42501';
  END IF;
  RETURN (
    WITH eligible AS MATERIALIZED (
      SELECT c.review_id,c.points,c.reason,c.point_note,c.appeal_state,c.appeal_reason,c.appeal_at,c.appeal_result,
        c.revoked_at,c.loss_amount,c.driver_ticket_id,o.tracking_code,o.id AS order_id,
        c.occurred_at+interval '336 hours' AS expires_at,c.occurred_at,
        (c.revoked_at IS NULL AND c.occurred_at+interval '336 hours'>statement_timestamp()) AS active,
        (c.appeal_state IS NULL AND c.revoked_at IS NULL) AS can_appeal,
        CASE WHEN c.wallet_adjustment_id IS NOT NULL THEN CASE WHEN c.revoked_at IS NULL THEN 'pending' ELSE 'reversed' END
          WHEN c.loss_amount>0 THEN 'covered' END AS payout_status,
        charge.amount AS wallet_charge,
        CASE WHEN p_review IS NOT NULL THEN (SELECT coalesce(jsonb_agg(jsonb_build_object(
          'id',pr.id,'stage',pr.stage,'storage_path',pr.storage_path) ORDER BY pr.captured_at),'[]')
          FROM public.order_delivery_proofs pr WHERE pr.order_id=o.id AND pr.driver_id=actor) END AS proofs, NULL::jsonb AS recovery
      FROM public.reviews r JOIN private.review_cases c ON c.review_id=r.id
      JOIN public.orders o ON o.id=r.order_id
      LEFT JOIN public.driver_wallet_transactions charge ON charge.id=c.wallet_adjustment_id
      WHERE r.reviewee_id=actor AND r.direction='customer_to_driver' AND r.rating BETWEEN 1 AND 3
        AND c.outcome='confirmed' AND c.points IS NOT NULL AND (p_review IS NULL OR r.id=p_review)
      UNION ALL
      SELECT c.id,c.points,c.reason,NULL,c.appeal_state,c.appeal_reason,c.appeal_at,c.appeal_result,
        NULL,c.loss_amount,c.driver_ticket_id,c.tracking_code,c.order_id,
        c.occurred_at+interval '336 hours',c.occurred_at,
        (c.appeal_state IS DISTINCT FROM 'pending' AND c.appeal_state IS DISTINCT FROM 'revoked'
          AND c.occurred_at+interval '336 hours'>statement_timestamp()),
        (c.appeal_state IS NULL AND c.approved_at+interval '168 hours'>statement_timestamp()),
        NULL,NULL,
        CASE WHEN p_review IS NOT NULL THEN (SELECT coalesce(jsonb_agg(jsonb_build_object(
          'id',pr.id,'stage',pr.stage,'storage_path',pr.storage_path) ORDER BY pr.captured_at),'[]')
          FROM public.order_delivery_proofs pr WHERE pr.order_id=c.order_id AND pr.driver_id=actor) END,
        jsonb_build_object('version',c.version,'category',c.category,'gross_amount',c.gross_amount,
          'covered_amount',c.covered_amount,'amount_due',c.amount_due,'amount_collected',c.amount_collected,
          'amount_refunded',c.amount_refunded,
          'appeal_deadline',c.approved_at+interval '168 hours','measure',c.measure,'lock_days',c.lock_days,
          'locked_until',c.locked_until,'remaining_lock_seconds',c.remaining_lock_seconds)
      FROM public.driver_goods_recoveries c
      WHERE c.driver_id=actor AND c.approved_at IS NOT NULL AND (p_review IS NULL OR c.id=p_review)
    ), page AS (
      SELECT * FROM eligible ORDER BY occurred_at DESC,review_id LIMIT 25 OFFSET greatest(coalesce(p_offset,0),0)
    )
    SELECT jsonb_build_object('active_points',(SELECT coalesce(sum(points),0) FROM eligible WHERE active),
      'total',(SELECT count(*) FROM eligible),
      'items',coalesce(jsonb_agg(to_jsonb(page) ORDER BY occurred_at DESC,review_id),'[]')) FROM page
  );
END;
$$;

REVOKE ALL ON FUNCTION private.goods_recovery_custodians(uuid),private.goods_recovery_points(uuid,uuid),
  private.notify_goods_recovery(public.driver_goods_recoveries,uuid,text,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.get_goods_recovery_context(uuid),public.get_goods_recovery_driver_points(uuid,uuid),
  public.save_goods_recovery(uuid,uuid,timestamptz,text,text,bigint,integer,text,integer,integer),
  public.change_goods_recovery(uuid,integer,text,text,uuid[],bigint,integer,integer) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.get_goods_recovery_context(uuid),public.get_goods_recovery_driver_points(uuid,uuid),
  public.save_goods_recovery(uuid,uuid,timestamptz,text,text,bigint,integer,text,integer,integer),
  public.change_goods_recovery(uuid,integer,text,text,uuid[],bigint,integer,integer) TO authenticated;

CREATE OR REPLACE FUNCTION private.road_driver_candidates(p_order_id uuid)
 RETURNS TABLE(user_id uuid, current_lat double precision, current_lng double precision)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT d.user_id, d.current_lat, d.current_lng
  FROM public.orders o CROSS JOIN public.drivers d
  WHERE o.id = p_order_id
    AND o.driver_id IS NULL AND o.status IN ('pending','confirmed')
    AND o.assignment_timed_out_at IS NULL AND o.assignment_expires_at > now()
    AND o.payment_status IN ('paid','not_required')
    AND COALESCE(o.note,'') <> 'FREEPICK_DEMO_PERSISTENT'
    AND (o.offered_driver_id IS NULL OR o.offer_expires_at <= now())
    AND EXISTS(SELECT 1 FROM auth.users a WHERE a.id=d.user_id
      AND (a.banned_until IS NULL OR a.banned_until<=statement_timestamp()))
    AND d.is_available AND d.approval_status = 'approved'
    AND (d.acceptance_locked_until IS NULL OR d.acceptance_locked_until <= now())
    AND NOT private.goods_recovery_locked(d.user_id)
    AND private.driver_area_matches(d,o)
    AND (d.dispatch_mode<>'destination' OR (d.destination_expires_at>now() AND NOT public.ST_DWithin(public.ST_SetSRID(public.ST_MakePoint(d.current_lng,d.current_lat),4326)::public.geography,public.ST_SetSRID(public.ST_MakePoint(d.destination_lng,d.destination_lat),4326)::public.geography,300)))
    AND d.current_lat IS NOT NULL AND d.current_lng IS NOT NULL
    AND d.location_updated_at >= now() - interval '3 minutes'
    AND NOT (COALESCE(o.rejected_by,'[]'::jsonb) ? d.user_id::text)
    AND COALESCE((SELECT sum(w.available_delta) FROM public.driver_wallet_transactions w
      WHERE w.driver_id = d.user_id AND w.status = 'completed'),0) >= o.driver_advance_amount
    AND NOT EXISTS (SELECT 1 FROM public.orders a WHERE a.driver_id = d.user_id
      AND a.status IN ('assigned','picking_up','delivering','return_approved','returning')
      AND (NOT private.is_recipient_hold(a.delivery_hold)
        OR coalesce((a.delivery_hold->>'until')::timestamptz <= clock_timestamp(),true)
        OR a.delivery_hold->>'return_report_id' IS NOT NULL))
    AND NOT EXISTS (SELECT 1 FROM public.orders a WHERE a.id <> o.id
      AND a.offered_driver_id = d.user_id AND a.driver_id IS NULL
      AND a.assignment_timed_out_at IS NULL AND a.status IN ('pending','confirmed')
      AND a.offer_expires_at > now())
    -- Geographic distance only limits API work. Include a 200 m snapping margin.
    AND public.ST_DWithin(public.ST_SetSRID(public.ST_MakePoint(d.current_lng,d.current_lat),4326)::public.geography,
      public.ST_SetSRID(public.ST_MakePoint(o.pickup_lng,o.pickup_lat),4326)::public.geography,private.driver_dispatch_pickup_limit(d,o)+200)
  ORDER BY d.user_id;
$function$

;

CREATE OR REPLACE FUNCTION public.get_driver_acceptance_state()
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_now timestamptz := clock_timestamp();
  v_deadline timestamptz;
  v_count integer;
  v_recovery_deadline timestamptz;
  v_next_expiry timestamptz;
  v_reason text;
BEGIN
  IF v_actor IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = v_actor AND role = 'driver')
    THEN RAISE EXCEPTION 'DRIVER_ROLE_REQUIRED'; END IF;
  SELECT acceptance_locked_until INTO v_deadline
  FROM public.drivers WHERE user_id = v_actor;
  IF NOT FOUND THEN RAISE EXCEPTION 'DRIVER_PROFILE_NOT_FOUND'; END IF;

  SELECT count(*)::integer, min(transferred_at) + interval '30 minutes'
  INTO v_count, v_next_expiry FROM private.driver_transfer_window(v_actor, v_now);
  IF v_deadline > v_now AND EXISTS (
    SELECT 1 FROM public.order_status_logs
    WHERE logged_by = v_actor AND title = 'Đã tính đơn vào khóa chuyển đơn'
      AND created_at + interval '30 minutes' = v_deadline
  ) THEN v_reason := 'offer_transfers'; END IF;

  SELECT max(c.locked_until) INTO v_recovery_deadline
  FROM public.driver_goods_recoveries c WHERE c.driver_id=v_actor AND c.locked_until>v_now;
  RETURN jsonb_build_object(
    'server_now', v_now, 'locked_until', greatest(v_deadline,v_recovery_deadline),
    'lock_reason', CASE WHEN v_recovery_deadline IS NOT NULL AND
      (v_deadline IS NULL OR v_recovery_deadline>=v_deadline) THEN 'goods_recovery' ELSE v_reason END,
    'goods_recovery_until',v_recovery_deadline,
    'operational_lock_until',v_deadline,
    'transfer_count', v_count, 'transfer_next_expiry_at', v_next_expiry
  );
END;
$$;

-- An offer that expires while acceptance is blocked must not be counted as a refusal.
CREATE FUNCTION private.goods_recovery_locked_at(p_driver uuid,p_at timestamptz)
RETURNS boolean LANGUAGE sql STABLE SET search_path='' AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.driver_goods_recoveries c
    CROSS JOIN LATERAL (
      SELECT (e.detail->'after'->>'locked_until')::timestamptz AS locked_until
      FROM private.driver_goods_recovery_events e
      WHERE e.recovery_id=c.id AND e.created_at<=p_at
      ORDER BY e.id DESC LIMIT 1
    ) state
    WHERE c.driver_id=p_driver AND c.approved_at<=p_at AND state.locked_until>p_at
  )
$$;
REVOKE ALL ON FUNCTION private.goods_recovery_locked_at(uuid,timestamptz) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION private.record_driver_offer_refusal(p_order_id uuid, p_driver_user_id uuid, p_status public.order_status, p_occurred_at timestamp with time zone, p_expired boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_now timestamptz;
  v_locked_until timestamptz;
  v_count integer;
BEGIN
  -- Callers already hold the order row. Match acceptance's assignment gate,
  -- then lock the driver before checking audit/threshold; retries are harmless.
  PERFORM pg_advisory_xact_lock(
    hashtextextended('driver-assignment:' || p_driver_user_id::text, 0)
  );
  SELECT acceptance_locked_until INTO v_locked_until
  FROM public.drivers WHERE user_id = p_driver_user_id FOR UPDATE;
  IF NOT FOUND THEN RETURN; END IF;
  v_now := clock_timestamp();
  IF p_occurred_at IS NULL OR p_occurred_at > v_now THEN RETURN; END IF;
  IF p_expired THEN
    PERFORM private.driver_account_access_gate(p_driver_user_id);
    IF private.account_disabled_at(p_driver_user_id,p_occurred_at)
      OR private.goods_recovery_locked_at(p_driver_user_id,p_occurred_at) THEN RETURN; END IF;
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.order_status_logs
    WHERE order_id = p_order_id AND logged_by = p_driver_user_id
      AND title = 'Tài xế từ chối lời mời'
  ) THEN RETURN; END IF;

  INSERT INTO public.order_status_logs(
    order_id, status, title, description, logged_by, created_at
  ) VALUES (
    p_order_id, p_status, 'Tài xế từ chối lời mời',
    CASE WHEN p_expired
      THEN 'Tài xế không phản hồi trước khi lời mời hết hạn. Tính một lượt từ chối; hệ thống chuyển lời mời.'
      ELSE 'Tài xế chuyển lời mời đến tài xế phù hợp tiếp theo. Tính một lượt từ chối.'
    END, p_driver_user_id, p_occurred_at
  );

  -- Preserve an existing cooldown, including the separate late-delivery rule.
  -- Expiry is still audited, but cannot extend or shorten a running lock.
  IF v_locked_until > v_now THEN RETURN; END IF;
  SELECT count(*)::integer INTO v_count
  FROM private.driver_transfer_window(p_driver_user_id, v_now);
  IF v_count < 4 THEN RETURN; END IF;

  v_locked_until := v_now + interval '30 minutes';
  UPDATE public.drivers SET acceptance_locked_until = v_locked_until,
    updated_at = v_now WHERE user_id = p_driver_user_id;
  INSERT INTO public.order_status_logs(
    order_id, status, title, description, logged_by, created_at
  )
  SELECT recent.order_id, recent.status, 'Đã tính đơn vào khóa chuyển đơn',
    format('4 đơn từ chối (chuyển hoặc hết thời gian nhận) trong 30 phút; khóa nhận đơn mới đến %s. Không tính lại đơn này.',
      v_locked_until), p_driver_user_id, v_now
  FROM private.driver_transfer_window(p_driver_user_id, v_now) recent
  ORDER BY recent.transferred_at, recent.order_id LIMIT 4;
  INSERT INTO public.notifications(
    user_id, title, body, type, is_read, order_id, created_at
  ) VALUES (
    p_driver_user_id, 'Tạm khóa nhận đơn 30 phút',
    'Bạn đã từ chối 4 đơn trong 30 phút gần nhất (chuyển đơn hoặc hết thời gian nhận). Hết 30 phút bạn có thể nhận đơn mới.',
    'system', false, p_order_id, v_now
  );
END;
$function$;
