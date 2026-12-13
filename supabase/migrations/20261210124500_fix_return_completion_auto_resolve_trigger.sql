-- Fix driver return completion failing with 403 ("Reporter can only reopen a
-- waiting report by replying") after 20261206094500_auto_close_incidents_on_terminal_order.sql.
--
-- Root cause:
-- 1. confirm_order_return updated public.orders to 'returned' first, which fired
--    orders_close_terminal_monitoring_tickets -> auto_resolve_incidents_on_terminal_order.
-- 2. auto_resolve_incidents_on_terminal_order updated public.risk_reports while
--    auth.uid() was still the driver and before order_returns.status became
--    'returned', so validate_risk_report_write rejected the update with 42501.
-- 3. Even after auto-resolving, confirm_order_return tried to update the already
--    released intervention and already resolved risk report again.

CREATE OR REPLACE FUNCTION private.auto_resolve_incidents_on_terminal_order(
  p_order_id uuid DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_report record;
  v_resolved integer := 0;
  v_note text;
BEGIN
  -- 1. Release any lingering cargo-hold interventions on terminal orders.
  PERFORM set_config(
    'giaohang.auto_resolve_terminal_order',
    COALESCE(p_order_id::text, '*'),
    true
  );

  UPDATE public.risk_report_interventions AS i
  SET
    state = 'released',
    driver_released_at = COALESCE(i.driver_released_at, clock_timestamp()),
    updated_at = clock_timestamp()
  FROM public.orders AS o
  WHERE i.order_id = o.id
    AND (p_order_id IS NULL OR o.id = p_order_id)
    AND o.status IN (
      'delivered'::public.order_status,
      'returned'::public.order_status
    )
    AND i.state IN ('return_required', 'handoff_required');

  PERFORM set_config('giaohang.auto_resolve_terminal_order', '', true);

  -- 2. Resolve open/in-progress risk reports linked to completed/returned orders.
  FOR v_report IN
    SELECT r.id, r.status AS from_status, o.status AS order_status
    FROM public.risk_reports AS r
    JOIN public.orders AS o ON o.id = r.order_id
    WHERE (p_order_id IS NULL OR r.order_id = p_order_id)
      AND o.status IN (
        'delivered'::public.order_status,
        'returned'::public.order_status
      )
      AND r.status NOT IN ('resolved', 'dismissed')
    FOR UPDATE OF r SKIP LOCKED
  LOOP
    v_note := CASE
      WHEN v_report.order_status = 'returned'::public.order_status
        THEN 'Đơn hàng đã hoàn hàng thành công; hệ thống tự động kết thúc sự cố liên quan.'
      ELSE 'Đơn hàng đã giao thành công; hệ thống tự động kết thúc sự cố liên quan.'
    END;

    PERFORM set_config(
      'giaohang.auto_resolve_terminal_report',
      v_report.id::text,
      true
    );

    UPDATE public.risk_reports
    SET
      status = 'resolved',
      resolution = COALESCE(NULLIF(trim(resolution), ''), v_note),
      resolved_at = COALESCE(resolved_at, clock_timestamp()),
      updated_at = clock_timestamp()
    WHERE id = v_report.id;

    PERFORM set_config('giaohang.auto_resolve_terminal_report', '', true);

    INSERT INTO public.risk_report_events (
      risk_report_id,
      actor_id,
      event_type,
      from_status,
      to_status,
      details
    ) VALUES (
      v_report.id,
      NULL,
      'status_changed',
      v_report.from_status,
      'resolved',
      jsonb_build_object(
        'auto_resolved', true,
        'reason', 'order_terminal_auto_resolved',
        'order_status', v_report.order_status::text,
        'resolution', v_note
      )
    );

    v_resolved := v_resolved + 1;
  END LOOP;

  RETURN v_resolved;
END;
$$;

REVOKE ALL ON FUNCTION private.auto_resolve_incidents_on_terminal_order(uuid)
  FROM public, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION private.enforce_risk_intervention_owner()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  actor_id uuid := (SELECT auth.uid());
  actor_role public.user_role;
  report_assignee uuid;
BEGIN
  IF actor_id IS NULL THEN RETURN NEW; END IF;

  IF TG_OP = 'UPDATE'
    AND current_setting('giaohang.auto_resolve_terminal_order', true)
      IN ('*', OLD.order_id::text)
    AND OLD.state IN ('return_required', 'handoff_required')
    AND NEW.state = 'released'
    AND EXISTS (
      SELECT 1
      FROM public.orders AS o
      WHERE o.id = OLD.order_id
        AND o.status IN (
          'delivered'::public.order_status,
          'returned'::public.order_status
        )
    ) THEN
    RETURN NEW;
  END IF;

  SELECT role INTO actor_role FROM public.users WHERE id = actor_id;
  SELECT assigned_to INTO report_assignee FROM public.risk_reports WHERE id = NEW.risk_report_id;

  IF actor_role IN ('support', 'admin') THEN
    IF report_assignee IS DISTINCT FROM actor_id THEN
      RAISE EXCEPTION 'Only the assigned staff member can change intervention' USING ERRCODE = '42501';
    END IF;
    RETURN NEW;
  END IF;

  IF actor_role = 'driver' AND OLD.driver_id = actor_id
    AND OLD.state IN ('return_required', 'handoff_required') AND NEW.state = 'released'
  THEN RETURN NEW; END IF;

  -- Only the atomic cancel command can mark the private mission cancelled.
  IF actor_role = 'driver' AND OLD.driver_id = actor_id
    AND OLD.state = 'return_required' AND NEW.state = 'continue_delivery'
    AND (to_jsonb(NEW) - ARRAY['state', 'instruction', 'updated_at']) =
        (to_jsonb(OLD) - ARRAY['state', 'instruction', 'updated_at'])
    AND EXISTS (
      SELECT 1
      FROM public.order_returns r
      JOIN public.risk_reports report ON report.id = r.risk_report_id
      WHERE r.order_id = OLD.order_id AND r.risk_report_id = OLD.risk_report_id
        AND r.driver_id = actor_id AND r.status = 'cancelled'
        AND report.category = 'contact_issue'
    )
  THEN RETURN NEW; END IF;

  RAISE EXCEPTION 'User cannot change this intervention' USING ERRCODE = '42501';
END;
$$;

CREATE OR REPLACE FUNCTION private.validate_risk_report_write()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  actor_id uuid := (SELECT auth.uid());
  actor_role public.user_role;
  assignee_role public.user_role;
  order_customer_id uuid;
  order_driver_id uuid;
  accepting boolean := false;
  taking_over boolean := false;
BEGIN
  SELECT role INTO actor_role FROM public.users WHERE id = actor_id;

  IF actor_id IS NULL OR actor_role IS NULL THEN
    IF TG_OP = 'UPDATE' AND actor_id IS NULL THEN
      NEW.updated_at := now();
      RETURN NEW;
    END IF;
    RAISE EXCEPTION 'Authenticated user profile is required'
      USING ERRCODE = '42501';
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.severity := 'medium';
    IF NEW.status = 'waiting_admin' THEN
      NEW.status := CASE WHEN NEW.assigned_to IS NULL THEN 'open' ELSE 'investigating' END;
    END IF;
    IF actor_role IN (
      'support'::public.user_role,
      'admin'::public.user_role
    ) THEN
      IF NEW.order_id IS NULL THEN
        NEW.scope := 'system';
        NEW.source := CASE
          WHEN NEW.source = 'support_ticket' THEN NEW.source
          ELSE 'system'
        END;
      ELSE
        NEW.scope := 'order';
      END IF;
    ELSIF actor_role IN (
      'customer'::public.user_role,
      'driver'::public.user_role
    ) THEN
      IF NEW.order_id IS NULL THEN
        RAISE EXCEPTION 'Participants can only report an order incident'
          USING ERRCODE = '42501';
      END IF;
      SELECT customer_id, driver_id
      INTO order_customer_id, order_driver_id
      FROM public.orders WHERE id = NEW.order_id;
      IF NOT (
        (actor_role = 'customer'::public.user_role
          AND order_customer_id = actor_id)
        OR (actor_role = 'driver'::public.user_role
          AND order_driver_id = actor_id)
      ) THEN
        RAISE EXCEPTION 'Reporter is not a participant of this order'
          USING ERRCODE = '42501';
      END IF;
      IF NEW.status <> 'open'
        OR NEW.assigned_to IS NOT NULL
        OR NEW.source <> 'manual' THEN
        RAISE EXCEPTION 'Participant report fields cannot be elevated'
          USING ERRCODE = '42501';
      END IF;
      NEW.scope := 'order';
      NEW.component := NULL;
    ELSE
      RAISE EXCEPTION 'Role cannot create risk reports'
        USING ERRCODE = '42501';
    END IF;
    NEW.reported_by := actor_id;
    NEW.updated_by := actor_id;
    NEW.reporter_role_snapshot := actor_role::text;
    NEW.created_at := now();
    NEW.updated_at := now();
    NEW.response_due_at := COALESCE(
      NEW.response_due_at,
      NEW.triage_due_at,
      now() + interval '10 minutes'
    );
    RETURN NEW;
  END IF;

  IF current_setting('giaohang.auto_resolve_terminal_report', true) = OLD.id::text
    AND NEW.status = 'resolved'
    AND EXISTS (
      SELECT 1
      FROM public.orders AS o
      WHERE o.id = OLD.order_id
        AND o.status IN (
          'delivered'::public.order_status,
          'returned'::public.order_status
        )
    ) THEN
    NEW.resolved_at := COALESCE(OLD.resolved_at, now());
    NEW.updated_at := now();
    RETURN NEW;
  END IF;

  IF actor_role IN (
    'customer'::public.user_role,
    'driver'::public.user_role
  ) THEN
    IF actor_role = 'driver'::public.user_role
      AND OLD.status IN ('investigating', 'action_required')
      AND NEW.status = 'resolved'
      AND EXISTS (
        SELECT 1
        FROM public.order_returns completed_return
        WHERE completed_return.risk_report_id = OLD.id
          AND completed_return.driver_id = actor_id
          AND (completed_return.status = 'returned'
            OR (completed_return.status = 'cancelled'
              AND OLD.category = 'contact_issue'))
      )
      AND (
        to_jsonb(NEW) - ARRAY[
          'status', 'resolution', 'resolved_at', 'updated_by', 'updated_at'
        ]
      ) = (
        to_jsonb(OLD) - ARRAY[
          'status', 'resolution', 'resolved_at', 'updated_by', 'updated_at'
        ]
      ) THEN
      IF NEW.resolution IS NULL OR char_length(trim(NEW.resolution)) < 3 THEN
        RAISE EXCEPTION 'Resolution is required when closing a risk report'
          USING ERRCODE = '23514';
      END IF;
      NEW.resolved_at := COALESCE(OLD.resolved_at, now());
      NEW.updated_by := actor_id;
      NEW.updated_at := now();
      RETURN NEW;
    END IF;

    IF OLD.reported_by = actor_id
      AND OLD.status = 'waiting_customer'
      AND NEW.status = 'investigating'
      AND NEW.updated_by = actor_id
      AND (to_jsonb(NEW) - ARRAY['status', 'updated_by', 'updated_at'])
        = (to_jsonb(OLD) - ARRAY['status', 'updated_by', 'updated_at']) THEN
      NEW.updated_at := now();
      RETURN NEW;
    END IF;
    RAISE EXCEPTION 'Reporter can only reopen a waiting report by replying'
      USING ERRCODE = '42501';
  END IF;

  IF actor_role NOT IN (
    'support'::public.user_role,
    'admin'::public.user_role
  ) THEN
    RAISE EXCEPTION 'Only Support or Admin can update risk reports'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.status <> 'action_required'
    AND EXISTS (
      SELECT 1
      FROM public.risk_report_interventions intervention
      WHERE intervention.risk_report_id = OLD.id
        AND intervention.state = 'return_required'
    ) THEN
    RAISE EXCEPTION 'RETURN_REPORT_STATUS_LOCKED'
      USING ERRCODE = '23514';
  END IF;

  accepting := OLD.assigned_to IS NULL
    AND NEW.assigned_to = actor_id
    AND OLD.status = 'open'
    AND NEW.status = 'investigating';

  taking_over := actor_role = 'admin'::public.user_role
    AND OLD.assigned_to IS DISTINCT FROM actor_id
    AND NEW.assigned_to = actor_id
    AND NEW.status = OLD.status;

  IF NOT accepting
    AND NOT taking_over
    AND OLD.assigned_to IS DISTINCT FROM actor_id THEN
    RAISE EXCEPTION 'Only the assigned staff member can update this report'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.assigned_to IS NOT NULL THEN
    SELECT role INTO assignee_role
    FROM public.users
    WHERE id = NEW.assigned_to;
    IF assignee_role NOT IN (
      'support'::public.user_role,
      'admin'::public.user_role
    ) THEN
      RAISE EXCEPTION 'Risk report assignee must be Support or Admin'
        USING ERRCODE = '23514';
    END IF;
  END IF;

  IF NEW.order_id IS DISTINCT FROM OLD.order_id
    OR NEW.reported_by IS DISTINCT FROM OLD.reported_by
    OR NEW.reporter_role_snapshot IS DISTINCT FROM OLD.reporter_role_snapshot
    OR NEW.source IS DISTINCT FROM OLD.source
    OR NEW.scope IS DISTINCT FROM OLD.scope THEN
    RAISE EXCEPTION 'Scope, order, reporter and source cannot be changed'
      USING ERRCODE = '23514';
  END IF;

  IF NEW.status IS DISTINCT FROM OLD.status
    AND NOT accepting
    AND NOT taking_over THEN
    IF NOT (
      (OLD.status = 'open' AND NEW.status IN ('investigating', 'dismissed'))
      OR (OLD.status = 'investigating' AND NEW.status IN (
        'action_required', 'waiting_customer', 'waiting_admin',
        'resolved', 'dismissed'
      ))
      OR (OLD.status = 'action_required' AND NEW.status IN (
        'investigating', 'waiting_customer', 'waiting_admin',
        'resolved', 'dismissed'
      ))
      OR (OLD.status = 'waiting_customer' AND NEW.status IN (
        'investigating', 'action_required', 'resolved', 'dismissed'
      ))
      OR (OLD.status = 'waiting_admin' AND NEW.status IN (
        'investigating', 'action_required', 'resolved', 'dismissed'
      ))
      OR (OLD.status IN ('resolved', 'dismissed')
        AND NEW.status = 'investigating')
    ) THEN
      RAISE EXCEPTION 'Invalid risk report status transition: % -> %',
        OLD.status, NEW.status USING ERRCODE = '23514';
    END IF;
  END IF;

  IF NEW.status IN ('resolved', 'dismissed') THEN
    IF NEW.resolution IS NULL OR char_length(trim(NEW.resolution)) < 3 THEN
      RAISE EXCEPTION 'Resolution is required when closing a risk report'
        USING ERRCODE = '23514';
    END IF;
    NEW.resolved_at := COALESCE(OLD.resolved_at, now());
  ELSE
    NEW.resolved_at := NULL;
  END IF;
  NEW.updated_by := actor_id;
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.confirm_order_return(
  p_order_id uuid,
  p_receiver_name text,
  p_note text DEFAULT NULL::text
)
RETURNS public.order_returns
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $$
DECLARE
  actor_id uuid := (SELECT auth.uid());
  return_order public.orders%ROWTYPE;
  order_return public.order_returns%ROWTYPE;
  intervention public.risk_report_interventions%ROWTYPE;
  return_proof public.order_delivery_proofs%ROWTYPE;
  distance_m double precision;
  delivery_earning bigint;
  advance_refunded boolean := false;
  normalized_receiver text := trim(COALESCE(p_receiver_name, ''));
  normalized_note text := NULLIF(trim(p_note), '');
BEGIN
  IF actor_id IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED'; END IF;
  IF char_length(normalized_receiver) NOT BETWEEN 2 AND 80 THEN
    RAISE EXCEPTION 'RETURN_RECEIVER_REQUIRED' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO return_order
  FROM public.orders
  WHERE id = p_order_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ORDER_NOT_FOUND'; END IF;

  SELECT * INTO order_return
  FROM public.order_returns
  WHERE order_id = p_order_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'RETURN_NOT_FOUND'; END IF;

  IF return_order.driver_id IS DISTINCT FROM actor_id
    OR order_return.driver_id IS DISTINCT FROM actor_id THEN
    RAISE EXCEPTION 'DRIVER_NOT_ASSIGNED' USING ERRCODE = '42501';
  END IF;
  IF return_order.status = 'returned'::public.order_status
    AND order_return.status = 'returned' THEN
    RETURN order_return;
  END IF;
  IF return_order.status <> 'returning'::public.order_status
    OR order_return.status <> 'returning' THEN
    RAISE EXCEPTION 'INVALID_RETURN_COMPLETE_STATE'
      USING ERRCODE = '23514';
  END IF;

  SELECT * INTO return_proof
  FROM public.order_delivery_proofs AS proof
  WHERE proof.order_id = p_order_id
    AND proof.driver_id = actor_id
    AND proof.stage = 'return'
  FOR UPDATE;
  IF NOT FOUND OR return_proof.captured_lat IS NULL
    OR return_proof.captured_lng IS NULL THEN
    RAISE EXCEPTION 'RETURN_PROOF_REQUIRED' USING ERRCODE = '23514';
  END IF;

  distance_m := 6371000 * acos(least(1.0, greatest(-1.0,
    cos(radians(order_return.destination_lat))
      * cos(radians(return_proof.captured_lat))
      * cos(radians(return_proof.captured_lng)
        - radians(order_return.destination_lng))
    + sin(radians(order_return.destination_lat))
      * sin(radians(return_proof.captured_lat))
  )));
  IF distance_m > 150 THEN
    RAISE EXCEPTION 'RETURN_OUTSIDE_GEOFENCE' USING ERRCODE = '23514';
  END IF;

  SELECT * INTO intervention
  FROM public.risk_report_interventions
  WHERE risk_report_id = order_return.risk_report_id
  FOR UPDATE;
  IF intervention.state <> 'return_required' THEN
    RAISE EXCEPTION 'RETURN_INTERVENTION_MISMATCH' USING ERRCODE = '23514';
  END IF;

  delivery_earning := round(greatest(COALESCE(
    return_order.driver_net_earning,
    return_order.delivery_fee,
    0
  ), 0))::bigint;

  -- Mark return mission, intervention, and primary risk report resolved before
  -- updating orders.status = 'returned' so the terminal-order trigger preserves
  -- driver resolution note/actor and never conflicts with return completion.
  UPDATE public.order_returns SET
    status = 'returned',
    fee_status = 'settled',
    receiver_name = normalized_receiver,
    proof_storage_path = return_proof.storage_path,
    arrived_at = COALESCE(arrived_at, return_proof.captured_at),
    returned_at = COALESCE(returned_at, clock_timestamp()),
    updated_at = clock_timestamp()
  WHERE id = order_return.id
  RETURNING * INTO order_return;

  UPDATE public.risk_report_interventions SET
    state = 'released',
    driver_released_at = clock_timestamp(),
    updated_at = clock_timestamp()
  WHERE risk_report_id = order_return.risk_report_id
    AND state <> 'released';

  UPDATE public.risk_reports SET
    status = 'resolved',
    resolution = COALESCE(normalized_note, 'Đã hoàn hàng về điểm trả.'),
    resolved_at = clock_timestamp(),
    updated_by = actor_id,
    updated_at = clock_timestamp()
  WHERE id = order_return.risk_report_id
    AND status NOT IN ('resolved', 'dismissed');

  UPDATE public.orders SET
    status = 'returned'::public.order_status,
    risk_hold_report_id = NULL,
    status_note = COALESCE(normalized_note, 'Đã hoàn hàng về điểm trả.'),
    updated_at = clock_timestamp()
  WHERE id = p_order_id;

  INSERT INTO public.driver_wallet_transactions (
    driver_id, order_id, transaction_type, amount, available_delta,
    idempotency_key, completed_at, metadata
  ) VALUES (
    actor_id,
    p_order_id,
    'return_delivery_earning',
    delivery_earning,
    delivery_earning,
    'order:' || p_order_id::text || ':return_delivery_earning',
    clock_timestamp(),
    jsonb_build_object(
      'return_id', order_return.id,
      'delivery_fee', round(return_order.delivery_fee)::bigint,
      'earning_kind', 'original_delivery_fee_for_returned_order'
    )
  ) ON CONFLICT (idempotency_key) DO NOTHING;

  INSERT INTO public.driver_wallet_transactions (
    driver_id, order_id, transaction_type, amount, available_delta,
    idempotency_key, completed_at, metadata
  ) VALUES (
    actor_id, p_order_id, 'return_earning',
    order_return.driver_return_earning,
    order_return.driver_return_earning,
    'order:' || p_order_id::text || ':return_earning',
    clock_timestamp(),
    jsonb_build_object(
      'return_id', order_return.id,
      'distance_m', order_return.route_distance_m,
      'fee_payer', order_return.fee_payer,
      'return_fee_rate_bps', private.business_number(return_order.business_policy, 'return_fee_rate_bps'),
      'delivery_fee', round(return_order.delivery_fee)::bigint
    )
  ) ON CONFLICT (idempotency_key) DO NOTHING;

  advance_refunded := private.release_paid_goods_deposit(
    return_order, actor_id, 'completed_physical_return', order_return.id
  ) > 0;

  IF return_order.cod_collection_amount > 0 AND EXISTS (
    SELECT 1
    FROM public.driver_wallet_transactions AS capture
    WHERE capture.order_id = p_order_id
      AND capture.driver_id = actor_id
      AND capture.transaction_type = 'cod_advance_capture'
      AND capture.status = 'completed'
  ) THEN
    INSERT INTO public.driver_wallet_transactions (
      driver_id, order_id, transaction_type, amount, available_delta,
      idempotency_key, completed_at, metadata
    ) VALUES (
      actor_id,
      p_order_id,
      'cod_release',
      return_order.driver_advance_amount,
      return_order.driver_advance_amount,
      'order:' || p_order_id::text || ':return_cod_release',
      clock_timestamp(),
      jsonb_build_object(
        'return_id', order_return.id,
        'reason', 'completed_physical_return'
      )
    ) ON CONFLICT (idempotency_key) DO NOTHING;
    advance_refunded := true;
  END IF;

  INSERT INTO public.order_status_logs (
    order_id, status, title, description, logged_by
  ) VALUES (
    p_order_id, 'returned'::public.order_status,
    'Hoàn hàng đã ghi nhận',
    'Kiện hàng đã được bàn giao cho ' || normalized_receiver
      || '. Cước giao và phí hoàn hàng đã được ghi nhận cho tài xế.',
    actor_id
  );

  INSERT INTO public.risk_report_events (
    risk_report_id, actor_id, event_type, from_status, to_status, details
  ) VALUES (
    order_return.risk_report_id, actor_id, 'return_completed',
    'action_required', 'resolved',
    jsonb_build_object(
      'return_id', order_return.id,
      'receiver_name', normalized_receiver,
      'proof_storage_path', return_proof.storage_path,
      'driver_delivery_earning', delivery_earning,
      'return_fee_amount', order_return.driver_return_earning,
      'driver_total_earning',
        delivery_earning + order_return.driver_return_earning,
      'driver_advance_refunded', advance_refunded
    )
  );

  PERFORM private.enqueue_case_notification(
    return_order.customer_id,
    'Đã hoàn hàng',
    'Kiện hàng đã được bàn giao lại thành công.',
    'order_return_completed',
    return_order.id
  );
  PERFORM private.enqueue_case_notification(
    actor_id,
    'Hoàn hàng đã ghi nhận',
    'Cước giao và phí hoàn hàng đã được cộng vào Ví Tài Xế.',
    'order_return_completed',
    return_order.id
  );
  RETURN order_return;
END;
$$;
