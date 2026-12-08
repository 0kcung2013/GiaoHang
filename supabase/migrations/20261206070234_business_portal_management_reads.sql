-- Read-only management queries for the owner portal. Existing workspace APIs
-- keep their signatures and remain available to Customer and Operations.
CREATE FUNCTION private.business_portal_fold(p_value text)
RETURNS text LANGUAGE sql IMMUTABLE SET search_path = ''
AS $$
  SELECT regexp_replace(
    replace(translate(lower(coalesce(p_value, '')),
      'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ',
      repeat('a',17) || repeat('e',11) || repeat('i',5) ||
      repeat('o',17) || repeat('u',11) || repeat('y',5) || 'd'), '-', ''),
    '[[:space:]]+', ' ', 'g');
$$;

CREATE FUNCTION private.get_business_portal_records(
  p_kind text, p_start timestamptz, p_end timestamptz, p_query text,
  p_type text, p_order_id uuid, p_offset integer
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_query text := btrim(private.business_portal_fold(p_query));
  v_rows jsonb;
BEGIN
  IF v_actor IS NULL OR private.business_owner(v_actor) IS DISTINCT FROM v_actor THEN
    RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE = '42501';
  END IF;
  IF p_start IS NULL OR p_end IS NULL OR p_end <= p_start
    OR p_end - p_start > interval '366 days' OR p_offset IS NULL
    OR p_offset NOT BETWEEN 0 AND 100000 OR length(coalesce(p_query, '')) > 100 THEN
    RAISE EXCEPTION 'BUSINESS_RANGE_INVALID' USING ERRCODE = '22023';
  END IF;
  IF p_order_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.orders WHERE id = p_order_id AND business_owner_id = v_actor
  ) THEN
    RETURN jsonb_build_object('rows', '[]'::jsonb, 'has_more', false);
  END IF;

  IF p_kind = 'transactions' THEN
    SELECT coalesce(jsonb_agg(row ORDER BY created_at DESC, id DESC), '[]'::jsonb)
    INTO v_rows FROM (
      SELECT t.id, t.created_at, to_jsonb(t) || jsonb_build_object(
        'tracking_code', o.tracking_code, 'creator_name', u.full_name
      ) AS row
      FROM public.customer_wallet_transactions t
      LEFT JOIN public.orders o ON o.id = t.order_id
      LEFT JOIN public.users u ON u.id = o.created_by_user_id
      WHERE t.customer_id = v_actor
        AND (o.business_owner_id = v_actor OR
          (t.order_id IS NULL AND t.metadata->>'business_owner_id' = v_actor::text))
        AND t.created_at >= p_start AND t.created_at < p_end
        AND (p_type IS NULL OR t.transaction_type = p_type)
        AND (p_order_id IS NULL OR t.order_id = p_order_id)
        AND (v_query = '' OR NOT EXISTS (
          SELECT 1 FROM regexp_split_to_table(v_query, ' ') AS terms(term)
          WHERE strpos(private.business_portal_fold(concat_ws(' ',
            t.id, t.order_id, t.payment_session_id, o.tracking_code,
            u.full_name, t.transaction_type,
            CASE t.transaction_type
              WHEN 'delivery_credit' THEN 'COD ghi có vào ví'
              WHEN 'delivery_fee_payment' THEN 'Thanh toán phí giao hàng'
              WHEN 'delivery_fee_refund' THEN 'Hoàn phí giao hàng'
              ELSE 'Biến động ví doanh nghiệp' END)), term) = 0
        ))
      ORDER BY t.created_at DESC, t.id DESC LIMIT 51 OFFSET p_offset
    ) page;
  ELSIF p_kind = 'audit' THEN
    SELECT coalesce(jsonb_agg(row ORDER BY created_at DESC, id DESC), '[]'::jsonb)
    INTO v_rows FROM (
      SELECT a.id, a.created_at, to_jsonb(a) ||
        jsonb_build_object('tracking_code', o.tracking_code) AS row
      FROM public.business_audit_events a
      LEFT JOIN public.orders o ON o.id = a.order_id AND o.business_owner_id = v_actor
      WHERE a.owner_id = v_actor AND a.created_at >= p_start AND a.created_at < p_end
        AND (p_order_id IS NULL OR a.order_id = p_order_id)
        AND (v_query = '' OR NOT EXISTS (
          SELECT 1 FROM regexp_split_to_table(v_query, ' ') AS terms(term)
          WHERE strpos(private.business_portal_fold(concat_ws(' ',
            a.id, a.order_id, a.transaction_id, o.tracking_code,
            a.actor_name, a.details->>'email', a.event_type,
            CASE a.event_type
              WHEN 'order_created' THEN 'Tạo đơn doanh nghiệp'
              WHEN 'payment_failed' THEN 'Thanh toán chưa thành công'
              WHEN 'membership_invite' THEN 'Mời nhân viên'
              WHEN 'membership_accept' THEN 'Tham gia doanh nghiệp'
              WHEN 'membership_decline' THEN 'Từ chối lời mời'
              WHEN 'membership_revoke' THEN 'Thu hồi thành viên'
              WHEN 'wallet_entry' THEN 'Ghi nhận giao dịch'
              WHEN 'wallet_state_changed' THEN 'Cập nhật giao dịch'
              ELSE 'Sự kiện doanh nghiệp' END)), term) = 0
        ))
      ORDER BY a.created_at DESC, a.id DESC LIMIT 51 OFFSET p_offset
    ) page;
  ELSE
    RAISE EXCEPTION 'BUSINESS_ACTIVITY_INVALID' USING ERRCODE = '22023';
  END IF;
  RETURN jsonb_build_object('rows', v_rows, 'has_more', jsonb_array_length(v_rows) > 50);
END;
$$;

CREATE FUNCTION private.get_business_portal_member(p_membership_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_result jsonb;
BEGIN
  IF v_actor IS NULL OR private.business_owner(v_actor) IS DISTINCT FROM v_actor THEN
    RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE = '42501';
  END IF;
  SELECT jsonb_build_object(
    'name', u.full_name,
    'created_at', m.created_at,
    'updated_at', m.updated_at,
    'events', coalesce((
      SELECT jsonb_agg(jsonb_build_object('event_type', a.event_type,
        'actor_name', a.actor_name, 'created_at', a.created_at)
        ORDER BY a.created_at DESC, a.id DESC)
      FROM public.business_audit_events a
      WHERE a.membership_id = m.id AND a.owner_id = v_actor
        AND a.event_type IN ('membership_invite', 'membership_accept',
          'membership_decline', 'membership_revoke')
    ), '[]'::jsonb)
  ) INTO v_result
  FROM public.business_memberships m
  LEFT JOIN public.users u ON u.id = m.member_id
  WHERE m.id = p_membership_id AND m.owner_id = v_actor;
  RETURN v_result;
END;
$$;

CREATE FUNCTION public.get_business_portal_records(
  p_kind text, p_start timestamptz, p_end timestamptz, p_query text,
  p_type text, p_order_id uuid, p_offset integer
) RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = ''
AS $$
  SELECT private.get_business_portal_records(p_kind, p_start, p_end, p_query, p_type, p_order_id, p_offset);
$$;

CREATE FUNCTION private.get_business_portal_workspace()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_workspace jsonb;
BEGIN
  IF v_actor IS NULL OR private.business_owner(v_actor) IS DISTINCT FROM v_actor THEN
    RAISE EXCEPTION 'BUSINESS_OWNER_REQUIRED' USING ERRCODE = '42501';
  END IF;
  v_workspace := private.get_business_workspace();
  RETURN v_workspace || jsonb_build_object('members', coalesce((
    SELECT jsonb_agg(to_jsonb(m) || jsonb_build_object('member_name', u.full_name)
      ORDER BY m.created_at DESC, m.id DESC)
    FROM public.business_memberships m
    LEFT JOIN public.users u ON u.id = m.member_id
    WHERE m.owner_id = v_actor
  ), '[]'::jsonb));
END;
$$;

CREATE FUNCTION public.get_business_portal_workspace()
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = ''
AS $$
  SELECT private.get_business_portal_workspace();
$$;

CREATE FUNCTION public.get_business_portal_member(p_membership_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = ''
AS $$
  SELECT private.get_business_portal_member(p_membership_id);
$$;

REVOKE ALL ON FUNCTION private.business_portal_fold(text),
  private.get_business_portal_workspace(), public.get_business_portal_workspace(),
  private.get_business_portal_member(uuid), public.get_business_portal_member(uuid),
  private.get_business_portal_records(text, timestamptz, timestamptz, text, text, uuid, integer),
  public.get_business_portal_records(text, timestamptz, timestamptz, text, text, uuid, integer)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION private.get_business_portal_member(uuid), public.get_business_portal_member(uuid),
  private.get_business_portal_workspace(), public.get_business_portal_workspace(),
  private.get_business_portal_records(text, timestamptz, timestamptz, text, text, uuid, integer),
  public.get_business_portal_records(text, timestamptz, timestamptz, text, text, uuid, integer)
  TO authenticated;

-- A business owner is a participant of the order only for requesting support.
-- Existing requester, timing and message policies continue to apply.
CREATE OR REPLACE FUNCTION private.guard_support_ticket_order_context()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_order record;
BEGIN
  IF NEW.order_id IS NULL THEN
    RETURN NEW;
  END IF;
  SELECT o.customer_id, o.driver_id, o.business_owner_id,
    o.status, o.actual_delivered_at
  INTO v_order FROM public.orders o WHERE o.id = NEW.order_id;
  IF NOT FOUND OR NOT coalesce(
    NEW.requester_id IN (v_order.customer_id, v_order.driver_id, v_order.business_owner_id), false
  ) THEN
    RAISE EXCEPTION 'Người yêu cầu không thuộc đơn hàng đã chọn.' USING ERRCODE = '23514';
  END IF;
  IF NEW.requester_id = auth.uid()
    AND NEW.requester_id = v_order.business_owner_id
    AND v_order.status = 'delivered'
    AND (v_order.actual_delivered_at IS NULL
      OR clock_timestamp() >= v_order.actual_delivered_at + interval '168 hours') THEN
    RAISE EXCEPTION 'CUSTOMER_ORDER_FEEDBACK_EXPIRED' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;

