-- A review is immutable customer feedback. A moderation decision and its audit
-- have separate access and retention from the feedback and participant chats.
CREATE TABLE private.review_cases (
  review_id uuid PRIMARY KEY REFERENCES public.reviews(id) ON DELETE RESTRICT,
  occurred_at timestamptz NOT NULL,
  assignee uuid REFERENCES public.users(id) ON DELETE RESTRICT,
  state text NOT NULL DEFAULT 'new' CHECK (state IN
    ('new','investigating','waiting_customer','waiting_driver','closed')),
  category text NOT NULL DEFAULT 'other' CHECK (category IN
    ('other','missing_goods','damaged_goods','late','conduct','contact')),
  outcome text CHECK (outcome IN ('confirmed','not_confirmed','insufficient')),
  reason text,
  points integer CHECK (points >= 0),
  point_note text,
  revoked_at timestamptz,
  customer_ticket_id uuid REFERENCES public.support_tickets(id) ON DELETE SET NULL,
  driver_ticket_id uuid REFERENCES public.support_tickets(id) ON DELETE SET NULL,
  appeal_state text CHECK (appeal_state IN ('pending','upheld','revoked')),
  appeal_reason text,
  appeal_proofs uuid[] NOT NULL DEFAULT '{}',
  appeal_at timestamptz,
  appeal_result text,
  loss_amount bigint NOT NULL DEFAULT 0 CHECK (loss_amount >= 0),
  wallet_adjustment_id uuid REFERENCES public.driver_wallet_transactions(id) ON DELETE RESTRICT,
  review_version integer NOT NULL DEFAULT 0 CHECK (review_version >= 0),
  CHECK ((state = 'closed') = (outcome IS NOT NULL)),
  CHECK (wallet_adjustment_id IS NULL OR loss_amount > 0)
);

CREATE TABLE private.review_case_events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  review_id uuid NOT NULL REFERENCES private.review_cases(review_id) ON DELETE RESTRICT,
  actor_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  action text NOT NULL,
  detail jsonb NOT NULL,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX review_case_events_history_idx ON private.review_case_events(review_id,id DESC);
CREATE INDEX review_cases_queue_idx ON private.review_cases(state,assignee,review_id);
CREATE INDEX review_cases_appeal_idx ON private.review_cases(appeal_at,review_id) WHERE appeal_state='pending';
CREATE INDEX reviews_driver_cases_idx ON public.reviews(reviewee_id,created_at DESC,id)
  WHERE direction='customer_to_driver' AND rating BETWEEN 1 AND 3;

ALTER TABLE private.review_cases ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.review_case_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.review_cases, private.review_case_events FROM PUBLIC, anon, authenticated;

ALTER TABLE public.notifications ADD COLUMN review_case_id uuid REFERENCES private.review_cases(review_id) ON DELETE SET NULL;
CREATE INDEX notifications_review_case_idx ON public.notifications(review_case_id) WHERE review_case_id IS NOT NULL;

ALTER TABLE public.driver_wallet_transactions DROP CONSTRAINT driver_wallet_transactions_transaction_type_check;
ALTER TABLE public.driver_wallet_transactions ADD CONSTRAINT driver_wallet_transactions_transaction_type_check CHECK(transaction_type IN
 ('vnpay_topup','cod_hold','cod_release','cod_advance_capture','platform_fee_capture','customer_platform_fee_capture',
  'prepaid_earning','cod_settlement','return_delivery_earning','return_earning',
  'review_goods_charge','review_goods_reversal'));

-- Only reviews submitted after rollout enter the queue.
CREATE FUNCTION private.seed_review_case() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  INSERT INTO private.review_cases(review_id,occurred_at)
  SELECT NEW.id, least(coalesce(o.actual_delivered_at,NEW.created_at),NEW.created_at)
  FROM public.orders o JOIN public.drivers d ON d.id=NEW.driver_id AND d.user_id=o.driver_id
  WHERE o.id=NEW.order_id AND o.status='delivered'
    AND ((NEW.direction='customer_to_driver' AND NEW.reviewer_id=o.customer_id AND NEW.reviewee_id=o.driver_id)
      OR (NEW.direction='driver_to_customer' AND NEW.reviewer_id=o.driver_id AND NEW.reviewee_id=o.customer_id))
  ON CONFLICT (review_id) DO NOTHING;
  RETURN NEW;
END;
$$;
CREATE TRIGGER reviews_seed_moderation AFTER INSERT ON public.reviews FOR EACH ROW
WHEN (NEW.rating BETWEEN 1 AND 3) EXECUTE FUNCTION private.seed_review_case();

CREATE FUNCTION private.review_wallet_preview(p_order uuid,p_driver uuid) RETURNS jsonb
LANGUAGE sql STABLE SET search_path = '' AS $$
  SELECT jsonb_build_object(
    'balance',(SELECT coalesce(sum(available_delta),0) FROM public.driver_wallet_transactions
      WHERE driver_id=p_driver AND status='completed'),
    'held',(SELECT greatest(coalesce(sum(held_delta),0),0) FROM public.driver_wallet_transactions
      WHERE order_id=p_order AND driver_id=p_driver AND status='completed'),
    'credited',(SELECT coalesce(sum(available_delta),0) FROM public.customer_wallet_transactions
      WHERE order_id=p_order AND status='completed'
        AND transaction_type IN ('delivery_credit','risk_credit','failed_delivery_credit')))
$$;

CREATE FUNCTION private.notify_review_driver(p_driver uuid,p_review uuid,p_order uuid,p_title text,p_body text)
RETURNS void LANGUAGE sql SET search_path = '' AS $$
  INSERT INTO public.notifications(user_id,title,body,type,order_id,review_case_id)
  VALUES(p_driver,p_title,p_body,'system',p_order,p_review)
$$;

CREATE FUNCTION public.list_support_review_cases(
  p_scope text DEFAULT 'active', p_query text DEFAULT '', p_direction text DEFAULT NULL,
  p_rating integer DEFAULT NULL, p_from date DEFAULT NULL, p_to date DEFAULT NULL,
  p_state text DEFAULT NULL, p_category text DEFAULT NULL, p_offset integer DEFAULT 0,
  p_newest boolean DEFAULT false, p_outcome text DEFAULT NULL
) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := private.require_risk_staff();
  needle text := lower(left(btrim(coalesce(p_query,'')),120));
BEGIN
  RETURN (
    WITH filtered AS MATERIALIZED (
      SELECT c.review_id,c.state,c.category,c.outcome,c.appeal_state,c.assignee,
        r.created_at,r.direction,r.rating,r.comment,r.tags,o.tracking_code,
        sender.full_name AS sender_name, recipient.full_name AS recipient_name, staff.full_name AS assignee_name
      FROM private.review_cases c JOIN public.reviews r ON r.id=c.review_id
      JOIN public.orders o ON o.id=r.order_id
      LEFT JOIN public.users sender ON sender.id=r.reviewer_id
      LEFT JOIN public.users recipient ON recipient.id=r.reviewee_id
      LEFT JOIN public.users staff ON staff.id=c.assignee
      WHERE (p_direction IS NULL OR r.direction=p_direction)
      AND (p_rating IS NULL OR r.rating=p_rating)
      AND (p_state IS NULL OR c.state=p_state)
      AND (p_category IS NULL OR c.category=p_category)
      AND (p_outcome IS NULL OR c.outcome=p_outcome)
      AND (p_from IS NULL OR r.created_at >= (p_from::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh'))
      AND (p_to IS NULL OR r.created_at < ((p_to+1)::timestamp AT TIME ZONE 'Asia/Ho_Chi_Minh'))
      AND (needle='' OR strpos(lower(concat_ws(' ',o.tracking_code,sender.full_name,recipient.full_name,
        sender.phone,recipient.phone)),needle)>0)
    ), scoped AS (
      SELECT * FROM filtered WHERE CASE p_scope WHEN 'mine' THEN assignee=actor AND state<>'closed'
        WHEN 'new' THEN state='new' WHEN 'closed' THEN state='closed'
        WHEN 'appeals' THEN appeal_state='pending' ELSE state<>'closed' END
    ), page AS (
      SELECT * FROM scoped ORDER BY
        CASE WHEN p_newest THEN created_at END DESC,
        CASE WHEN NOT p_newest THEN created_at END,review_id
      LIMIT 25 OFFSET greatest(coalesce(p_offset,0),0)
    )
    SELECT jsonb_build_object('total',(SELECT count(*) FROM scoped),
      'scopes',(SELECT jsonb_build_object('active',count(*) FILTER (WHERE state<>'closed'),
        'mine',count(*) FILTER (WHERE assignee=actor AND state<>'closed'),
        'new',count(*) FILTER (WHERE state='new'),'closed',count(*) FILTER (WHERE state='closed'),
        'appeals',count(*) FILTER (WHERE appeal_state='pending')) FROM filtered),
      'items',coalesce(jsonb_agg(to_jsonb(page)
      ORDER BY CASE WHEN p_newest THEN created_at END DESC,
        CASE WHEN NOT p_newest THEN created_at END,review_id),'[]'::jsonb)) FROM page
  );
END;
$$;

CREATE FUNCTION public.get_support_review_case(p_review uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = '' AS $$
DECLARE actor uuid := private.require_risk_staff();
BEGIN
  RETURN (
    SELECT to_jsonb(c) || jsonb_build_object(
      'mine',c.assignee=actor,'order_id',o.id,'tracking_code',o.tracking_code,'order_status',o.status,
      'goods_value',o.goods_value,'pickup_at',o.actual_picked_up_at,'delivered_at',o.actual_delivered_at,
      'created_at',r.created_at,'rating',r.rating,'direction',r.direction,'comment',r.comment,'tags',r.tags,
      'sender_name',sender.full_name,'sender_phone',sender.phone,'recipient_name',recipient.full_name,
      'recipient_phone',recipient.phone,'assignee_name',staff.full_name,'staff',(
        SELECT coalesce(jsonb_agg(jsonb_build_object('id',u.id,'name',u.full_name) ORDER BY u.full_name,u.id),'[]')
        FROM public.users u WHERE u.role IN ('admin','support')),
      'wallet',CASE WHEN r.direction='customer_to_driver' THEN private.review_wallet_preview(o.id,r.reviewee_id) END,
      'wallet_charge',(SELECT amount FROM public.driver_wallet_transactions WHERE id=c.wallet_adjustment_id),
      'appeal_stages',ARRAY(SELECT pr.stage FROM public.order_delivery_proofs pr WHERE pr.id=ANY(c.appeal_proofs)),
      'risk_ids',ARRAY(SELECT rr.id FROM public.risk_reports rr WHERE rr.order_id=o.id ORDER BY rr.created_at DESC),
      'related_reviews',ARRAY(SELECT other.id FROM public.reviews other JOIN private.review_cases related
        ON related.review_id=other.id WHERE other.order_id=o.id AND other.id<>r.id),
      'events',(SELECT coalesce(jsonb_agg(to_jsonb(log) ORDER BY log.id DESC),'[]') FROM (
        SELECT e.id,e.action,e.detail,e.created_at,u.full_name AS actor_name FROM private.review_case_events e
        JOIN public.users u ON u.id=e.actor_id WHERE e.review_id=r.id ORDER BY e.id DESC LIMIT 100
      ) log))
    FROM private.review_cases c JOIN public.reviews r ON r.id=c.review_id
    JOIN public.orders o ON o.id=r.order_id
    LEFT JOIN public.users sender ON sender.id=r.reviewer_id
    LEFT JOIN public.users recipient ON recipient.id=r.reviewee_id
    LEFT JOIN public.users staff ON staff.id=c.assignee
    WHERE c.review_id=p_review
  );
END;
$$;

-- The order and wallet are locked in the same order as delivery/acceptance.
-- Balance confirmation prevents stale previews, and the order key deduplicates a loss across cases.
CREATE FUNCTION private.charge_review_goods(
  p_review public.reviews,p_actor uuid,p_loss bigint,p_expected_balance bigint,
  p_expected_credited bigint,p_category text,p_reason text
) RETURNS uuid LANGUAGE plpgsql SET search_path = '' AS $$
DECLARE
  delivery public.orders%ROWTYPE;
  ledger jsonb;
  covered bigint;
  extra bigint;
  balance bigint;
  entry uuid;
BEGIN
  IF p_review.direction<>'customer_to_driver' OR p_category NOT IN ('missing_goods','damaged_goods') THEN
    RAISE EXCEPTION 'REVIEW_LOSS_INVALID' USING ERRCODE='22023';
  END IF;
  SELECT * INTO STRICT delivery FROM public.orders WHERE id=p_review.order_id FOR UPDATE;
  IF delivery.driver_id IS DISTINCT FROM p_review.reviewee_id
    OR (delivery.actual_picked_up_at IS NULL AND NOT EXISTS (SELECT 1 FROM public.order_delivery_proofs
      WHERE order_id=delivery.id AND driver_id=p_review.reviewee_id AND stage='pickup'))
    OR p_loss NOT BETWEEN 1 AND delivery.goods_value THEN
    RAISE EXCEPTION 'REVIEW_LOSS_INVALID' USING ERRCODE='22023';
  END IF;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_review.reviewee_id::text,0));
  ledger := private.review_wallet_preview(delivery.id,p_review.reviewee_id);
  balance := (ledger->>'balance')::bigint;
  covered := (ledger->>'credited')::bigint;
  IF balance IS DISTINCT FROM p_expected_balance OR covered IS DISTINCT FROM p_expected_credited THEN
    RAISE EXCEPTION 'REVIEW_WALLET_CHANGED' USING ERRCODE='40001';
  END IF;
  IF (ledger->>'held')::bigint>0 THEN
    RAISE EXCEPTION 'REVIEW_WALLET_HELD' USING ERRCODE='22023';
  END IF;
  extra := greatest(p_loss-covered,0);
  IF extra=0 THEN RETURN NULL; END IF;
  INSERT INTO public.driver_wallet_transactions(driver_id,order_id,transaction_type,amount,
    available_delta,idempotency_key,metadata,completed_at)
  VALUES(p_review.reviewee_id,delivery.id,'review_goods_charge',extra,-extra,
    'review_goods_charge:'||delivery.id,jsonb_build_object('review_id',p_review.id,'actor_id',p_actor,
      'reason',p_reason,'loss_amount',p_loss,'covered_amount',covered,
      'balance_before',balance,'balance_after',balance-extra,'payout_status','pending'),clock_timestamp())
  ON CONFLICT (idempotency_key) DO NOTHING RETURNING id INTO entry;
  IF entry IS NULL THEN RAISE EXCEPTION 'REVIEW_LOSS_ALREADY_RECORDED' USING ERRCODE='23505'; END IF;
  RETURN entry;
END;
$$;

CREATE FUNCTION public.update_support_review_case(
  p_review uuid,p_version integer,p_action text,p_reason text DEFAULT NULL,
  p_value text DEFAULT NULL,p_category text DEFAULT NULL,p_points integer DEFAULT NULL,
  p_loss bigint DEFAULT 0,p_balance bigint DEFAULT NULL,p_credited bigint DEFAULT NULL
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := private.require_risk_staff();
  item private.review_cases%ROWTYPE;
  original private.review_cases%ROWTYPE;
  review public.reviews%ROWTYPE;
  charge public.driver_wallet_transactions%ROWTYPE;
  note text := nullif(btrim(coalesce(p_reason,'')),'');
  ticket uuid;
  requester uuid;
BEGIN
  SELECT * INTO STRICT item FROM private.review_cases WHERE review_id=p_review FOR UPDATE;
  SELECT * INTO STRICT review FROM public.reviews WHERE id=p_review;
  IF item.review_version IS DISTINCT FROM p_version THEN
    RAISE EXCEPTION 'REVIEW_CHANGED' USING ERRCODE='40001';
  END IF;
  IF (p_action NOT IN ('claim','conversation') AND note IS NULL) OR length(note)>2000 THEN
    RAISE EXCEPTION 'REVIEW_REASON_REQUIRED' USING ERRCODE='22023';
  END IF;
  original := item;
  IF p_action='claim' AND item.state='new' THEN
    item.assignee:=actor;
    item.state:='investigating';
  ELSIF p_action='transfer' AND item.state<>'closed' AND item.assignee IS NOT NULL THEN
    SELECT id INTO item.assignee FROM public.users WHERE id=p_value::uuid AND role IN ('support','admin');
    IF item.assignee IS NULL THEN RAISE EXCEPTION 'REVIEW_STAFF_INVALID' USING ERRCODE='22023'; END IF;
  ELSIF p_action='state' AND item.assignee=actor AND item.state NOT IN ('new','closed')
    AND p_value IN ('investigating','waiting_customer','waiting_driver') THEN
    item.state:=p_value;
  ELSIF p_action='classify' AND item.assignee=actor AND item.state NOT IN ('new','closed') THEN
    item.category:=p_category;
  ELSIF p_action='conclude' AND item.assignee=actor AND item.state='investigating'
    AND p_value IN ('confirmed','not_confirmed','insufficient') THEN
    IF coalesce(p_loss,0)<0 OR coalesce(p_points,0)<0
      OR ((coalesce(p_loss,0)>0 OR coalesce(p_points,0)>0) AND
        (p_value<>'confirmed' OR review.direction<>'customer_to_driver')) THEN
      RAISE EXCEPTION 'REVIEW_CONCLUSION_INVALID' USING ERRCODE='22023';
    END IF;
    IF coalesce(p_loss,0)>0 AND p_points IS NULL THEN
      RAISE EXCEPTION 'REVIEW_POINTS_REQUIRED' USING ERRCODE='22023';
    END IF;
    item.category:=coalesce(p_category,item.category);
    item.state:='closed';
    item.outcome:=p_value;
    item.reason:=note;
    item.points:=CASE WHEN p_value='confirmed' AND review.direction='customer_to_driver' THEN p_points END;
    item.loss_amount:=coalesce(p_loss,0);
    IF item.loss_amount>0 THEN
      item.wallet_adjustment_id:=private.charge_review_goods(review,actor,item.loss_amount,p_balance,p_credited,item.category,note);
    END IF;
    IF item.points IS NOT NULL THEN
      PERFORM private.notify_review_driver(review.reviewee_id,p_review,review.order_id,
        'Đã xác nhận vi phạm','Mở Điểm vi phạm để xem kết luận và gửi kháng cáo.');
    END IF;
  ELSIF p_action='reopen' AND item.state='closed' AND item.points IS NULL THEN
    item.assignee:=actor;
    item.state:='investigating';
    item.outcome:=NULL;
    item.reason:=NULL;
  ELSIF p_action='adjust_points' AND item.state='closed' AND item.assignee=actor
    AND item.outcome='confirmed' AND item.points IS NOT NULL AND item.revoked_at IS NULL
    AND item.appeal_state IS DISTINCT FROM 'pending' AND p_points>=0 THEN
    item.points:=p_points;
    item.point_note:=note;
    PERFORM private.notify_review_driver(review.reviewee_id,p_review,review.order_id,
      'Đã điều chỉnh điểm vi phạm','Mở Điểm vi phạm để xem số điểm và lý do điều chỉnh.');
  ELSIF p_action='resolve_appeal' AND item.appeal_state='pending' AND p_value IN ('upheld','revoked') THEN
    item.appeal_state:=p_value;
    item.appeal_result:=note;
    IF p_value='revoked' THEN
      item.revoked_at:=clock_timestamp();
      IF item.wallet_adjustment_id IS NOT NULL THEN
        SELECT * INTO STRICT charge FROM public.driver_wallet_transactions WHERE id=item.wallet_adjustment_id;
        PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(charge.driver_id::text,0));
        INSERT INTO public.driver_wallet_transactions(driver_id,order_id,transaction_type,amount,
          available_delta,idempotency_key,metadata,completed_at)
        VALUES(charge.driver_id,charge.order_id,'review_goods_reversal',charge.amount,charge.amount,
          'review_goods_reversal:'||charge.id,jsonb_build_object('review_id',p_review,'actor_id',actor,
            'charge_id',charge.id,'reason',note),clock_timestamp()) ON CONFLICT (idempotency_key) DO NOTHING;
      END IF;
    END IF;
    PERFORM private.notify_review_driver(review.reviewee_id,p_review,review.order_id,
      CASE WHEN p_value='revoked' THEN 'Đã gỡ vi phạm' ELSE 'Giữ nguyên vi phạm' END,
      'Mở Điểm vi phạm để xem kết quả kháng cáo và lý do.');
  ELSIF p_action='conversation' AND p_value IN ('customer','driver') THEN
    ticket:=CASE WHEN p_value='customer' THEN item.customer_ticket_id ELSE item.driver_ticket_id END;
    IF ticket IS NOT NULL THEN RETURN; END IF;
    requester:=CASE WHEN (p_value='customer')=(review.direction='customer_to_driver')
      THEN review.reviewer_id ELSE review.reviewee_id END;
    INSERT INTO public.support_tickets(order_id,requester_id,created_by,assigned_to,subject,message)
    VALUES(review.order_id,requester,actor,actor,'Đối chiếu đơn giao hàng',
      'CSKH mở cuộc trao đổi để đối chiếu thông tin về đơn. Bạn có thể gửi ảnh hoặc thông tin liên quan tại đây.')
    RETURNING id INTO ticket;
    IF p_value='customer' THEN item.customer_ticket_id:=ticket; ELSE item.driver_ticket_id:=ticket; END IF;
  ELSE
    RAISE EXCEPTION 'REVIEW_ACTION_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  UPDATE private.review_cases SET assignee=item.assignee,state=item.state,category=item.category,
    outcome=item.outcome,reason=item.reason,points=item.points,point_note=item.point_note,revoked_at=item.revoked_at,
    customer_ticket_id=item.customer_ticket_id,driver_ticket_id=item.driver_ticket_id,
    appeal_state=item.appeal_state,appeal_result=item.appeal_result,loss_amount=item.loss_amount,
    wallet_adjustment_id=item.wallet_adjustment_id,review_version=review_version+1 WHERE review_id=p_review;
  INSERT INTO private.review_case_events(review_id,actor_id,action,detail) VALUES(p_review,actor,p_action,
    jsonb_strip_nulls(jsonb_build_object('reason',note,'value',p_value,'from_state',original.state,'to_state',item.state,
      'from_assignee',original.assignee,'to_assignee',item.assignee,'category',item.category,
      'from_points',original.points,'to_points',item.points,'loss_amount',item.loss_amount,
      'wallet_adjustment_id',item.wallet_adjustment_id,'ticket_id',ticket)));
END;
$$;

CREATE FUNCTION public.list_my_review_violations(p_review uuid DEFAULT NULL,p_offset integer DEFAULT 0)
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
          FROM public.order_delivery_proofs pr WHERE pr.order_id=o.id AND pr.driver_id=actor) END AS proofs
      FROM public.reviews r JOIN private.review_cases c ON c.review_id=r.id
      JOIN public.orders o ON o.id=r.order_id
      LEFT JOIN public.driver_wallet_transactions charge ON charge.id=c.wallet_adjustment_id
      WHERE r.reviewee_id=actor AND r.direction='customer_to_driver' AND r.rating BETWEEN 1 AND 3
        AND c.outcome='confirmed' AND c.points IS NOT NULL AND (p_review IS NULL OR r.id=p_review)
    ), page AS (
      SELECT * FROM eligible ORDER BY occurred_at DESC,review_id LIMIT 25 OFFSET greatest(coalesce(p_offset,0),0)
    )
    SELECT jsonb_build_object('active_points',(SELECT coalesce(sum(points),0) FROM eligible WHERE active),
      'total',(SELECT count(*) FROM eligible),
      'items',coalesce(jsonb_agg(to_jsonb(page) ORDER BY occurred_at DESC,review_id),'[]')) FROM page
  );
END;
$$;

CREATE FUNCTION public.submit_review_appeal(p_review uuid,p_reason text,p_proofs uuid[] DEFAULT '{}')
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  item private.review_cases%ROWTYPE;
  review public.reviews%ROWTYPE;
  note text := nullif(btrim(coalesce(p_reason,'')),'');
  proofs uuid[] := coalesce(p_proofs,'{}');
  ticket uuid;
BEGIN
  SELECT * INTO review FROM public.reviews WHERE id=p_review AND direction='customer_to_driver' AND reviewee_id=actor;
  IF NOT FOUND OR NOT EXISTS (SELECT 1 FROM public.users WHERE id=actor AND role='driver') THEN
    RAISE EXCEPTION 'REVIEW_APPEAL_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  SELECT * INTO STRICT item FROM private.review_cases WHERE review_id=p_review FOR UPDATE;
  IF item.appeal_state='pending' THEN RETURN; END IF;
  IF item.outcome IS DISTINCT FROM 'confirmed' OR item.points IS NULL OR item.appeal_state IS NOT NULL OR item.revoked_at IS NOT NULL THEN
    RAISE EXCEPTION 'REVIEW_APPEAL_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  IF note IS NULL OR length(note)>2000 OR cardinality(proofs)>3 OR EXISTS (
    SELECT 1 FROM unnest(proofs) proof(id) WHERE NOT EXISTS
      (SELECT 1 FROM public.order_delivery_proofs p WHERE p.id=proof.id AND p.order_id=review.order_id AND p.driver_id=actor)
  ) THEN RAISE EXCEPTION 'REVIEW_APPEAL_INVALID' USING ERRCODE='22023'; END IF;
  ticket:=item.driver_ticket_id;
  IF ticket IS NULL OR EXISTS (SELECT 1 FROM public.support_tickets WHERE id=ticket AND status IN ('closed','resolved')) THEN
    INSERT INTO public.support_tickets(order_id,requester_id,created_by,subject,message)
    VALUES(review.order_id,actor,actor,'Bổ sung bằng chứng kháng cáo',
      'Tôi muốn gửi thông tin đối chiếu cho kháng cáo của đơn này.') RETURNING id INTO ticket;
  END IF;
  UPDATE private.review_cases SET appeal_state='pending',appeal_reason=note,appeal_proofs=proofs,
    appeal_at=clock_timestamp(),driver_ticket_id=ticket,review_version=review_version+1 WHERE review_id=p_review;
  INSERT INTO private.review_case_events(review_id,actor_id,action,detail)
    VALUES(p_review,actor,'appeal',jsonb_build_object('reason',note,'proof_ids',proofs,'ticket_id',ticket,
      'previous_ticket_id',item.driver_ticket_id));
END;
$$;

REVOKE ALL ON FUNCTION private.seed_review_case(),private.review_wallet_preview(uuid,uuid),
  private.notify_review_driver(uuid,uuid,uuid,text,text),
  private.charge_review_goods(public.reviews,uuid,bigint,bigint,bigint,text,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.list_support_review_cases(text,text,text,integer,date,date,text,text,integer,boolean,text),
  public.get_support_review_case(uuid),public.update_support_review_case(uuid,integer,text,text,text,text,integer,bigint,bigint,bigint),
  public.list_my_review_violations(uuid,integer),public.submit_review_appeal(uuid,text,uuid[]) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.list_support_review_cases(text,text,text,integer,date,date,text,text,integer,boolean,text),
  public.get_support_review_case(uuid),public.update_support_review_case(uuid,integer,text,text,text,text,integer,bigint,bigint,bigint),
  public.list_my_review_violations(uuid,integer),public.submit_review_appeal(uuid,text,uuid[]) TO authenticated;
