-- Khi CSKH hủy đơn trước khi lấy hàng vì lý do shop đóng cửa / không lấy được hàng:
-- 1) Hủy luôn đơn hàng (status = 'cancelled'), giải phóng tiền giữ COD của tài xế và đánh dấu hoàn tiền trả trước nếu có.
-- 2) Đóng báo cáo sự cố (resolved) & can thiệp (released) (kích hoạt tự động đóng ticket hỗ trợ liên quan).
-- 3) Gửi thông báo cho người tạo đơn (customer_id) biết hệ thống đã hủy đơn.
-- Các lý do khác (vd. tài xế hỏng xe) giữ nguyên hành vi gỡ phân công để tìm tài xế khác.

CREATE OR REPLACE FUNCTION public.hold_risk_order_before_pickup(
  p_report_id uuid,
  p_instruction text DEFAULT NULL::text
)
 RETURNS risk_report_interventions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  actor_id uuid := private.require_risk_staff();
  report public.risk_reports%ROWTYPE;
  intervention public.risk_report_interventions%ROWTYPE;
  v_order public.orders%ROWTYPE;
  previous_state text;
  previous_report_status text;
  instruction_text text := COALESCE(NULLIF(trim(p_instruction), ''),
    'CSKH đã hủy đơn cho tài xế trước khi nhận hàng.');
  is_shop_closed boolean := false;
  v_release_amount bigint := 0;
BEGIN
  SELECT * INTO report FROM public.risk_reports
    WHERE id = p_report_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Risk report not found' USING ERRCODE = 'P0002';
  END IF;
  IF report.assigned_to IS DISTINCT FROM actor_id THEN
    RAISE EXCEPTION 'Only the assigned staff member can cancel the driver'
      USING ERRCODE = '42501';
  END IF;
  SELECT * INTO intervention FROM public.risk_report_interventions
    WHERE risk_report_id = p_report_id FOR UPDATE;
  IF NOT FOUND OR intervention.order_id IS DISTINCT FROM report.order_id THEN
    RAISE EXCEPTION 'Order intervention not found' USING ERRCODE = '23514';
  END IF;
  -- confirm_driver_pickup uses the same order lock. Recheck custody after locking.
  SELECT * INTO v_order FROM public.orders
    WHERE id = report.order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found' USING ERRCODE = 'P0002';
  END IF;

  -- A completed cancellation stays idempotent, including after reassignment or order cancel.
  IF intervention.state = 'released'
    AND intervention.driver_released_at IS NOT NULL
    AND EXISTS (SELECT 1 FROM public.risk_report_events event
      WHERE event.risk_report_id = p_report_id
        AND (
          (event.details->>'operation' = 'support_driver_reassignment'
            AND event.details->>'order_requeued' = 'true')
          OR event.details->>'operation' = 'support_shop_closed_order_cancelled'
        )) THEN
    RETURN intervention;
  END IF;

  -- Repair a previously completed pre-pickup release without cancelling twice.
  IF intervention.state = 'held_before_pickup'
    AND intervention.driver_released_at IS NOT NULL
    AND v_order.status = 'risk_hold'::public.order_status
    AND v_order.driver_id IS NULL
    AND v_order.risk_hold_report_id = p_report_id THEN
    PERFORM public.resume_risk_held_order(p_report_id);
    SELECT * INTO intervention FROM public.risk_report_interventions
      WHERE risk_report_id = p_report_id;
    RETURN intervention;
  END IF;
  IF report.status NOT IN ('investigating', 'action_required') THEN
    RAISE EXCEPTION 'Accept the report before holding the order'
      USING ERRCODE = '23514';
  END IF;
  IF intervention.state NOT IN ('awaiting_triage', 'handoff_required') THEN
    RAISE EXCEPTION 'Operational decision already exists' USING ERRCODE = '23514';
  END IF;
  IF v_order.status NOT IN ('assigned'::public.order_status, 'picking_up'::public.order_status)
    OR v_order.actual_picked_up_at IS NOT NULL
    OR v_order.driver_id IS NULL THEN
    RAISE EXCEPTION 'Only an uncollected order can release its driver'
      USING ERRCODE = '23514';
  END IF;
  IF intervention.driver_id IS DISTINCT FROM v_order.driver_id THEN
    RAISE EXCEPTION 'Intervention no longer belongs to the assigned driver'
      USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM public.risk_report_interventions other
      WHERE other.order_id = v_order.id AND other.risk_report_id <> p_report_id
        AND other.state IN ('return_required', 'handoff_required')) THEN
    RAISE EXCEPTION 'Another custody decision is pending' USING ERRCODE = '23514';
  END IF;

  previous_state := intervention.state;
  previous_report_status := report.status;

  is_shop_closed := lower(
    coalesce(report.title, '') || ' ' ||
    coalesce(report.description, '') || ' ' ||
    coalesce(instruction_text, '')
  ) ~ '(shop đóng cửa|cửa hàng đóng cửa|quán đóng cửa|điểm lấy hàng đóng cửa|không lấy được hàng|nghỉ bán|shop dong cua|cua hang dong cua|quan dong cua|khong lay duoc hang|nghi ban|đóng cửa|dong cua)';

  IF is_shop_closed THEN
    -- Giải phóng tiền tạm giữ COD của tài xế (an toàn, idempotent như cancel_customer_order).
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(v_order.driver_id::text, 0)
    );
    SELECT COALESCE(sum(tx.held_delta), 0)::bigint INTO v_release_amount
    FROM public.driver_wallet_transactions tx
    WHERE tx.driver_id = v_order.driver_id
      AND tx.order_id = v_order.id
      AND tx.status = 'completed';
    IF v_release_amount > 0 THEN
      INSERT INTO public.driver_wallet_transactions (
        driver_id, order_id, transaction_type, amount,
        available_delta, held_delta, idempotency_key, completed_at
      ) VALUES (
        v_order.driver_id, v_order.id, 'cod_release', v_release_amount,
        v_release_amount, -v_release_amount,
        'order:' || v_order.id::text || ':cod_release', clock_timestamp()
      )
      ON CONFLICT (idempotency_key) DO NOTHING;
    END IF;

    -- Hủy luôn đơn hàng và đánh dấu hoàn tiền trả trước nếu có.
    UPDATE public.orders SET
      status = 'cancelled'::public.order_status,
      status_note = instruction_text,
      risk_hold_report_id = NULL,
      payment_status = CASE
        WHEN delivery_fee_payer = 'sender' AND payment_status = 'paid'
          THEN 'refund_required'
        ELSE payment_status END,
      cancelled_at = clock_timestamp(),
      updated_at = now()
    WHERE id = v_order.id RETURNING * INTO v_order;

    IF v_order.payment_status = 'refund_required' THEN
      UPDATE public.order_payment_sessions session
      SET status = 'refund_required', updated_at = clock_timestamp()
      WHERE session.order_id = v_order.id AND session.status = 'paid';
    END IF;

    INSERT INTO public.order_status_logs(order_id, status, title, description, logged_by)
      VALUES (
        v_order.id,
        'cancelled'::public.order_status,
        'Hệ thống đã hủy đơn',
        instruction_text,
        actor_id
      );

    UPDATE public.risk_report_interventions SET
      state = 'released',
      driver_id = v_order.driver_id,
      decided_by = actor_id,
      decided_at = now(),
      instruction = instruction_text,
      driver_released_at = now(),
      resolved_by = actor_id,
      resolved_at = now(),
      updated_at = now()
    WHERE risk_report_id = p_report_id RETURNING * INTO intervention;

    UPDATE public.risk_reports SET
      status = 'resolved',
      resolution = instruction_text,
      resolved_at = COALESCE(resolved_at, now()),
      updated_by = actor_id,
      updated_at = now()
    WHERE id = p_report_id RETURNING * INTO report;

    INSERT INTO public.risk_report_events(
      risk_report_id, actor_id, event_type, from_status, to_status, note, details
    ) VALUES (
      p_report_id, actor_id, 'intervention_changed',
      previous_report_status, report.status, instruction_text,
      jsonb_build_object(
        'state', intervention.state,
        'previous_state', previous_state,
        'driver_released', true,
        'order_cancelled', true,
        'operation', 'support_shop_closed_order_cancelled'
      )
    );

    -- Thông báo cho người tạo đơn (khách hàng) biết hệ thống đã hủy đơn.
    IF v_order.customer_id IS NOT NULL THEN
      INSERT INTO public.notifications(
        user_id, type, title, body, order_id, risk_report_id
      ) VALUES (
        v_order.customer_id,
        'order_update',
        'Hệ thống đã hủy đơn hàng',
        format(
          'Đơn %s đã bị hệ thống hủy do điểm lấy hàng đóng cửa / không thể lấy hàng.',
          v_order.tracking_code
        ),
        v_order.id,
        p_report_id
      );
    END IF;

    RETURN intervention;
  END IF;

  UPDATE public.orders SET
    status = 'risk_hold'::public.order_status,
    driver_id = NULL,
    risk_hold_report_id = p_report_id,
    status_note = instruction_text,
    updated_at = now()
  WHERE id = v_order.id;
  INSERT INTO public.order_status_logs(order_id, status, title, description, logged_by)
    VALUES (v_order.id, 'risk_hold'::public.order_status,
      'CSKH đã hủy đơn cho tài xế', instruction_text, actor_id);
  -- Retain driver_id here so existing participant RLS can deliver the release.
  UPDATE public.risk_report_interventions SET
    state = 'held_before_pickup',
    driver_id = v_order.driver_id,
    decided_by = actor_id,
    decided_at = now(),
    instruction = instruction_text,
    driver_released_at = now(),
    updated_at = now()
  WHERE risk_report_id = p_report_id RETURNING * INTO intervention;
  IF report.status = 'investigating' THEN
    UPDATE public.risk_reports SET status = 'action_required', updated_by = actor_id
      WHERE id = p_report_id RETURNING * INTO report;
  END IF;
  INSERT INTO public.risk_report_events(
    risk_report_id, actor_id, event_type, from_status, to_status, note, details
  ) VALUES (p_report_id, actor_id, 'intervention_changed',
    previous_report_status, report.status, instruction_text,
    jsonb_build_object('state', intervention.state, 'previous_state', previous_state,
      'driver_released', true, 'operation', 'support_pre_pickup_cancellation'));
  -- Resume and dispatch inside this RPC transaction; no committed risk_hold.
  PERFORM public.resume_risk_held_order(p_report_id);
  SELECT * INTO intervention FROM public.risk_report_interventions
    WHERE risk_report_id = p_report_id;
  RETURN intervention;
END;
$function$;
