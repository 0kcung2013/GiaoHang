-- Read-only Command Center snapshot RPC for Support (CSKH) role.
-- Strictly read-only: no writes, no RLS changes, no PII exposed in payload.
-- Index supports time-range dashboard aggregation and recent order feeds.

CREATE INDEX IF NOT EXISTS orders_created_at_desc_idx
  ON public.orders (created_at DESC);

-- Matches SupportTicket.isAutomaticMonitoringNotice in Dart and
-- private.support_digital_twin_snapshot(): only unattended pre-pickup
-- reclamation notices are excluded from human CSKH workload / SLA KPIs.
CREATE OR REPLACE FUNCTION private.is_automatic_monitoring_ticket(
  p_ticket public.support_tickets
)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  SELECT
    btrim(coalesce(p_ticket.subject, '')) IN (
      'Giám sát: thu hồi phân công',
      'Giám sát: tìm tài xế thay thế'
    )
    AND p_ticket.assigned_to IS NULL
    AND p_ticket.first_response_at IS NULL
    AND p_ticket.risk_report_id IS NULL
    AND coalesce(p_ticket.message, '') LIKE
      '%Chưa nhận hàng. Hệ thống thu hồi phân công và tìm tài xế thay thế.%'
    AND coalesce(p_ticket.message, '') NOT LIKE '%CSKH cần liên hệ xác minh%'
    AND NOT EXISTS (
      SELECT 1
      FROM public.case_messages m
      WHERE m.ticket_id = p_ticket.id
        AND m.sender_role_snapshot <> 'system'
    );
$$;

-- Normalize legacy English, Vietnamese, and mojibake vehicle_type values.
CREATE OR REPLACE FUNCTION private.normalize_vehicle_type(p_raw text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $$
DECLARE
  v text := lower(btrim(coalesce(p_raw, '')));
BEGIN
  IF v = '' THEN
    RETURN 'Chưa cập nhật';
  END IF;
  IF v IN ('xe máy', 'xe may', 'xe mÃ¡y', 'motorbike', 'motorcycle', 'bike')
     OR v LIKE '%xe máy%' OR v LIKE '%xe may%' THEN
    RETURN 'Xe máy';
  END IF;
  IF v IN ('ô tô con', 'ô tô', 'o to', 'o to con', 'Ã´ tÃ´', 'Ã´ tÃ´ con', 'car')
     OR v LIKE '%ô tô%' OR v LIKE '%o to%' THEN
    RETURN 'Ô tô con';
  END IF;
  IF v IN ('xe tải', 'xe tai', 'xe tải nhỏ', 'xe táº£i', 'truck', 'van')
     OR v LIKE '%xe tải%' OR v LIKE '%xe tai%' THEN
    RETURN 'Xe tải';
  END IF;
  RETURN btrim(p_raw);
END;
$$;

CREATE OR REPLACE FUNCTION private.support_dashboard_snapshot(
  p_range text DEFAULT 'all'
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_now timestamptz := statement_timestamp();
  v_range text := lower(btrim(coalesce(p_range, 'all')));
  v_start timestamptz;
  v_today_vn timestamp;
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM public.users u
    WHERE u.id = auth.uid()
      AND u.role = 'support'::public.user_role
      AND private.account_enabled(u.id)
  ) THEN
    RAISE EXCEPTION 'Support access required' USING ERRCODE = '42501';
  END IF;

  IF v_range NOT IN ('today', '7d', '30d', 'all') THEN
    RAISE EXCEPTION 'Unsupported range: %', p_range USING ERRCODE = '22023';
  END IF;

  v_today_vn := date_trunc('day', v_now AT TIME ZONE 'Asia/Ho_Chi_Minh');
  v_start := CASE v_range
    WHEN 'today' THEN v_today_vn AT TIME ZONE 'Asia/Ho_Chi_Minh'
    WHEN '7d'    THEN (v_today_vn - interval '6 days') AT TIME ZONE 'Asia/Ho_Chi_Minh'
    WHEN '30d'   THEN (v_today_vn - interval '29 days') AT TIME ZONE 'Asia/Ho_Chi_Minh'
    ELSE NULL
  END;

  RETURN (
    WITH scoped_orders AS MATERIALIZED (
      SELECT
        o.id,
        o.tracking_code,
        o.driver_id,
        o.status::text AS status,
        o.pickup_lat,
        o.pickup_lng,
        o.item_category,
        o.payment_mode,
        o.payment_method,
        o.payment_status,
        o.estimated_delivery_at,
        o.actual_delivered_at,
        o.assignment_expires_at,
        o.assignment_timed_out_at,
        o.driver_monitoring,
        o.created_at,
        o.updated_at,
        CASE
          WHEN o.driver_id IS NOT NULL
            THEN 'TX-' || upper(left(o.driver_id::text, 4))
        END AS driver_code,
        (
          o.status::text = 'delivered'
          AND o.estimated_delivery_at IS NOT NULL
          AND o.actual_delivered_at IS NOT NULL
          AND o.actual_delivered_at > o.estimated_delivery_at
        ) AS is_delivered_late,
        (
          o.status::text IN ('assigned', 'picking_up', 'delivering')
          AND o.estimated_delivery_at IS NOT NULL
          AND o.estimated_delivery_at < v_now
        ) AS is_active_overdue
      FROM public.orders o
      WHERE v_start IS NULL OR o.created_at >= v_start
    ),
    classified_tickets AS MATERIALIZED (
      SELECT
        s.id,
        s.order_id,
        o.tracking_code AS code,
        o.pickup_lat AS lat,
        o.pickup_lng AS lng,
        CASE
          WHEN o.driver_id IS NOT NULL
            THEN 'TX-' || upper(left(o.driver_id::text, 4))
        END AS driver_code,
        s.subject,
        s.status,
        s.priority,
        s.created_at,
        s.updated_at,
        s.first_response_at,
        s.response_due_at,
        private.is_automatic_monitoring_ticket(s) AS is_auto,
        (
          s.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
        ) AS is_open,
        (
          s.status IN ('open', 'in_progress', 'waiting_customer', 'waiting_admin')
          AND s.first_response_at IS NULL
          AND s.response_due_at IS NOT NULL
          AND s.response_due_at < v_now
        ) AS is_sla_overdue
      FROM public.support_tickets s
      LEFT JOIN public.orders o ON o.id = s.order_id
    ),
    scoped_tickets AS MATERIALIZED (
      SELECT *
      FROM classified_tickets
      WHERE v_start IS NULL OR created_at >= v_start
    ),
    scoped_risks AS MATERIALIZED (
      SELECT
        r.id,
        r.order_id,
        o.tracking_code AS code,
        o.pickup_lat AS lat,
        o.pickup_lng AS lng,
        CASE
          WHEN o.driver_id IS NOT NULL
            THEN 'TX-' || upper(left(o.driver_id::text, 4))
        END AS driver_code,
        r.category,
        r.severity,
        r.status,
        r.title,
        r.response_due_at,
        r.first_response_at,
        r.created_at,
        r.updated_at
      FROM public.risk_reports r
      LEFT JOIN public.orders o ON o.id = r.order_id
      WHERE v_start IS NULL OR r.created_at >= v_start
    ),
    active_jobs AS MATERIALIZED (
      SELECT o.id, o.driver_id
      FROM public.orders o
      WHERE o.driver_id IS NOT NULL
        AND o.status::text IN (
          'assigned', 'picking_up', 'delivering',
          'risk_hold', 'return_approved', 'returning'
        )
    ),
    fleet_live AS MATERIALIZED (
      SELECT
        d.user_id AS id,
        'TX-' || upper(left(d.user_id::text, 4)) AS code,
        d.current_lat AS lat,
        d.current_lng AS lng,
        d.location_updated_at AS gps_at,
        private.normalize_vehicle_type(d.vehicle_type) AS vehicle_type,
        d.approval_status::text AS approval_status,
        d.is_available,
        b.busy,
        coalesce(
          NOT b.busy
          AND d.approval_status::text = 'approved'
          AND d.is_available
          AND private.account_enabled(d.user_id)
          AND (d.acceptance_locked_until IS NULL OR d.acceptance_locked_until <= v_now)
          AND d.location_updated_at BETWEEN v_now - interval '3 minutes' AND v_now + interval '5 seconds'
          AND d.current_lat IS NOT NULL
          AND d.current_lng IS NOT NULL,
          false
        ) AS ready,
        (
          d.location_updated_at BETWEEN v_now - interval '3 minutes' AND v_now + interval '5 seconds'
          AND d.current_lat IS NOT NULL
          AND d.current_lng IS NOT NULL
          AND (d.current_lat <> 0 OR d.current_lng <> 0)
        ) AS has_fresh_gps_3m
      FROM public.drivers d
      CROSS JOIN LATERAL (
        SELECT EXISTS (
          SELECT 1 FROM active_jobs j WHERE j.driver_id = d.user_id
        ) AS busy
      ) b
    ),
    hourly_orders AS (
      SELECT
        extract(hour FROM created_at AT TIME ZONE 'Asia/Ho_Chi_Minh')::int AS hr,
        count(*)::int AS cnt
      FROM scoped_orders
      GROUP BY 1
    ),
    hourly_tickets AS (
      SELECT
        extract(hour FROM created_at AT TIME ZONE 'Asia/Ho_Chi_Minh')::int AS hr,
        count(*)::int AS cnt
      FROM scoped_tickets
      WHERE NOT is_auto
      GROUP BY 1
    ),
    hourly_series AS (
      SELECT
        gs.hr AS hour,
        coalesce(ho.cnt, 0) AS orders,
        coalesce(ht.cnt, 0) AS human_tickets
      FROM generate_series(0, 23) AS gs(hr)
      LEFT JOIN hourly_orders ho ON ho.hr = gs.hr
      LEFT JOIN hourly_tickets ht ON ht.hr = gs.hr
      ORDER BY gs.hr
    ),
    order_stats AS (
      SELECT
        count(*)::int AS total_orders,
        count(*) FILTER (WHERE status = 'delivered')::int AS delivered_count,
        count(*) FILTER (WHERE status = 'cancelled')::int AS cancelled_count,
        count(*) FILTER (WHERE status = 'returned')::int AS returned_count,
        count(*) FILTER (WHERE status IN ('delivered', 'cancelled', 'returned'))::int AS terminal_orders,
        count(*) FILTER (WHERE estimated_delivery_at IS NOT NULL)::int AS orders_with_deadline,
        count(*) FILTER (WHERE status = 'delivered' AND estimated_delivery_at IS NOT NULL)::int AS delivered_with_deadline,
        count(*) FILTER (WHERE is_delivered_late)::int AS delivered_late_count,
        count(*) FILTER (WHERE is_active_overdue)::int AS active_overdue_orders,
        count(*) FILTER (WHERE status IN ('pending', 'confirmed'))::int AS waiting_pickup,
        count(*) FILTER (WHERE status IN ('assigned', 'picking_up', 'delivering', 'risk_hold', 'return_approved', 'returning'))::int AS in_progress,
        count(*) FILTER (WHERE status IN ('cancelled', 'returned'))::int AS cancelled_returned
      FROM scoped_orders
    ),
    ticket_stats AS (
      SELECT
        count(*) FILTER (WHERE is_open AND NOT is_auto)::int AS open_human_tickets,
        count(*) FILTER (WHERE is_open AND is_auto)::int AS open_auto_tickets,
        count(*) FILTER (WHERE is_sla_overdue AND NOT is_auto)::int AS overdue_human_tickets,
        count(*) FILTER (WHERE is_sla_overdue AND is_auto)::int AS overdue_auto_tickets,
        count(*) FILTER (WHERE NOT is_auto AND first_response_at IS NOT NULL)::int AS human_frt_sample_size,
        round(
          avg(extract(epoch FROM (first_response_at - created_at)) / 60.0)
          FILTER (WHERE NOT is_auto AND first_response_at IS NOT NULL)::numeric,
          1
        ) AS avg_human_frt_min
      FROM scoped_tickets
    ),
    live_ticket_stats AS (
      SELECT
        count(*) FILTER (WHERE is_open AND NOT is_auto)::int AS live_open_human_tickets,
        count(*) FILTER (WHERE is_sla_overdue AND NOT is_auto)::int AS live_overdue_human_tickets
      FROM classified_tickets
    ),
    alert_items AS (
      -- 1) Live orders with driver_monitoring GPS missing >= 5m or not departed >= 5m
      SELECT
        'monitoring_gps'::text AS type,
        CASE
          WHEN coalesce(
            extract(epoch FROM (v_now - coalesce(
              nullif(o.driver_monitoring->>'last_received_at', '')::timestamptz,
              nullif(o.driver_monitoring->>'accepted_at', '')::timestamptz
            ))) / 60.0, 0
          ) >= 9 THEN 'critical'
          ELSE 'high'
        END AS severity,
        o.id::text AS entity_id,
        o.id::text AS order_id,
        o.tracking_code AS code,
        CASE WHEN o.driver_id IS NOT NULL THEN 'TX-' || upper(left(o.driver_id::text, 4)) END AS driver_code,
        o.pickup_lat AS lat,
        o.pickup_lng AS lng,
        'Mất GPS / chậm xuất phát đang giám sát (' ||
          round(coalesce(
            extract(epoch FROM (v_now - coalesce(
              nullif(o.driver_monitoring->>'last_received_at', '')::timestamptz,
              nullif(o.driver_monitoring->>'accepted_at', '')::timestamptz
            ))) / 60.0, 0
          )::numeric, 0)::text || ' phút)' AS message,
        coalesce(
          nullif(o.driver_monitoring->>'last_received_at', '')::timestamptz,
          nullif(o.driver_monitoring->>'accepted_at', '')::timestamptz,
          o.updated_at
        ) AS at,
        false AS is_auto
      FROM public.orders o
      WHERE o.driver_monitoring IS NOT NULL
        AND o.status::text IN ('assigned', 'picking_up', 'delivering', 'risk_hold', 'return_approved', 'returning')
        AND (
          extract(epoch FROM (v_now - coalesce(
            nullif(o.driver_monitoring->>'last_received_at', '')::timestamptz,
            nullif(o.driver_monitoring->>'accepted_at', '')::timestamptz
          ))) >= 300
          OR (
            o.status::text = 'assigned'
            AND nullif(o.driver_monitoring->>'departed_at', '') IS NULL
            AND nullif(o.driver_monitoring->>'at_pickup_at', '') IS NULL
            AND extract(epoch FROM (v_now - nullif(o.driver_monitoring->>'accepted_at', '')::timestamptz)) >= 300
          )
        )

      UNION ALL

      -- 2) Open human tickets breaching SLA
      SELECT
        'ticket_sla_overdue'::text AS type,
        CASE WHEN t.priority = 'high' THEN 'critical' ELSE 'high' END AS severity,
        t.id::text AS entity_id,
        t.order_id::text AS order_id,
        t.code,
        t.driver_code,
        t.lat,
        t.lng,
        'Hồ sơ CSKH quá hạn SLA: ' || left(t.subject, 90) AS message,
        coalesce(t.response_due_at, t.created_at) AS at,
        false AS is_auto
      FROM classified_tickets t
      WHERE t.is_sla_overdue AND NOT t.is_auto

      UNION ALL

      -- 3) Open high/critical risk reports
      SELECT
        'risk_high_critical'::text AS type,
        r.severity AS severity,
        r.id::text AS entity_id,
        r.order_id::text AS order_id,
        o.tracking_code AS code,
        CASE WHEN o.driver_id IS NOT NULL THEN 'TX-' || upper(left(o.driver_id::text, 4)) END AS driver_code,
        o.pickup_lat AS lat,
        o.pickup_lng AS lng,
        'Sự cố mức ' || upper(r.severity) || ': ' || left(r.title, 90) AS message,
        r.created_at AS at,
        false AS is_auto
      FROM public.risk_reports r
      LEFT JOIN public.orders o ON o.id = r.order_id
      WHERE r.status NOT IN ('resolved', 'dismissed')
        AND r.severity IN ('high', 'critical')

      UNION ALL

      -- 4) Waiting orders expiring soon (<= 5 min remaining, or active waiting)
      SELECT
        'order_expiring'::text AS type,
        CASE
          WHEN o.assignment_expires_at <= v_now + interval '5 minutes' THEN 'high'
          ELSE 'warning'
        END AS severity,
        o.id::text AS entity_id,
        o.id::text AS order_id,
        o.tracking_code AS code,
        NULL::text AS driver_code,
        o.pickup_lat AS lat,
        o.pickup_lng AS lng,
        'Đơn chờ tìm tài xế còn ' ||
          greatest(0, ceil(extract(epoch FROM (o.assignment_expires_at - v_now)) / 60.0))::int::text ||
          ' phút' AS message,
        o.assignment_expires_at AS at,
        false AS is_auto
      FROM public.orders o
      WHERE o.driver_id IS NULL
        AND o.status::text IN ('pending', 'confirmed')
        AND o.payment_status IN ('paid', 'not_required')
        AND o.assignment_timed_out_at IS NULL
        AND o.assignment_expires_at > v_now

      UNION ALL

      -- 5) Automatic monitoring log notices (clearly tagged is_auto = true)
      SELECT
        'auto_monitoring'::text AS type,
        'info'::text AS severity,
        t.id::text AS entity_id,
        t.order_id::text AS order_id,
        t.code,
        t.driver_code,
        t.lat,
        t.lng,
        left(t.subject, 90) AS message,
        t.created_at AS at,
        true AS is_auto
      FROM (
        SELECT *
        FROM classified_tickets
        WHERE is_auto
          AND (v_start IS NULL OR created_at >= v_start)
        ORDER BY created_at DESC
        LIMIT 10
      ) t
    ),
    feed_union AS (
      SELECT
        'order'::text AS kind,
        o.id::text AS id,
        o.id::text AS order_id,
        o.tracking_code AS code,
        o.created_at AS at,
        o.pickup_lat AS lat,
        o.pickup_lng AS lng,
        o.status AS status,
        o.driver_code,
        CASE WHEN o.is_delivered_late OR o.is_active_overdue THEN 'late' ELSE 'normal' END AS level,
        o.estimated_delivery_at AS sla_due_at,
        (o.is_delivered_late OR o.is_active_overdue) AS sla_overdue,
        coalesce(nullif(btrim(o.item_category), ''), 'other') AS title
      FROM scoped_orders o

      UNION ALL

      SELECT
        'ticket'::text AS kind,
        t.id::text AS id,
        t.order_id::text AS order_id,
        t.code,
        t.created_at AS at,
        t.lat,
        t.lng,
        t.status,
        t.driver_code,
        t.priority AS level,
        t.response_due_at AS sla_due_at,
        t.is_sla_overdue AS sla_overdue,
        t.subject AS title
      FROM scoped_tickets t
      WHERE NOT t.is_auto

      UNION ALL

      SELECT
        'risk'::text AS kind,
        r.id::text AS id,
        r.order_id::text AS order_id,
        r.code,
        r.created_at AS at,
        r.lat,
        r.lng,
        r.status,
        r.driver_code,
        r.severity AS level,
        r.response_due_at AS sla_due_at,
        (
          r.status NOT IN ('resolved', 'dismissed')
          AND r.first_response_at IS NULL
          AND r.response_due_at IS NOT NULL
          AND r.response_due_at < v_now
        ) AS sla_overdue,
        r.title
      FROM scoped_risks r
    )
    SELECT jsonb_build_object(
      'meta', jsonb_build_object(
        'generated_at', v_now,
        'range', v_range,
        'range_start', v_start,
        'timezone', 'Asia/Ho_Chi_Minh'
      ),
      'kpis', (
        SELECT jsonb_build_object(
          'total_orders', os.total_orders,
          'open_human_tickets', ts.open_human_tickets,
          'open_auto_tickets', ts.open_auto_tickets,
          'delivered_count', os.delivered_count,
          'cancelled_count', os.cancelled_count,
          'returned_count', os.returned_count,
          'terminal_orders', os.terminal_orders,
          'success_rate_pct', CASE
            WHEN os.terminal_orders > 0
              THEN round((os.delivered_count * 100.0 / os.terminal_orders)::numeric, 1)
            ELSE NULL
          END,
          'orders_with_deadline', os.orders_with_deadline,
          'delivered_with_deadline', os.delivered_with_deadline,
          'delivered_late_count', os.delivered_late_count,
          'active_overdue_orders', os.active_overdue_orders,
          'overdue_human_tickets', ts.overdue_human_tickets,
          'overdue_auto_tickets', ts.overdue_auto_tickets,
          'live_open_human_tickets', lts.live_open_human_tickets,
          'live_overdue_human_tickets', lts.live_overdue_human_tickets,
          'avg_human_frt_min', ts.avg_human_frt_min,
          'human_frt_sample_size', ts.human_frt_sample_size
        )
        FROM order_stats os, ticket_stats ts, live_ticket_stats lts
      ),
      'overview', jsonb_build_object(
        'approved_drivers', (
          SELECT count(*)::int FROM fleet_live WHERE approval_status = 'approved'
        ),
        'online_drivers', (
          SELECT count(*)::int FROM fleet_live
          WHERE approval_status = 'approved' AND (is_available OR busy)
        ),
        'ready_drivers_3m', (
          SELECT count(*)::int FROM fleet_live WHERE ready
        ),
        'business_customers', (
          SELECT count(*)::int
          FROM public.users
          WHERE role = 'customer'::public.user_role
            AND customer_type = 'business'
        ),
        'support_staff', (
          SELECT count(*)::int
          FROM public.users
          WHERE role = 'support'::public.user_role
            AND private.account_enabled(id)
        )
      ),
      'hourly', coalesce(
        (
          SELECT jsonb_agg(
            jsonb_build_object(
              'hour', hs.hour,
              'orders', hs.orders,
              'human_tickets', hs.human_tickets
            ) ORDER BY hs.hour
          )
          FROM hourly_series hs
        ),
        '[]'::jsonb
      ),
      'status_counts', (
        SELECT jsonb_build_object(
          'waiting_pickup', os.waiting_pickup,
          'in_progress', os.in_progress,
          'delivered', os.delivered_count,
          'late', os.delivered_late_count + os.active_overdue_orders,
          'cancelled_returned', os.cancelled_returned
        )
        FROM order_stats os
      ),
      'donuts', jsonb_build_object(
        'risk_categories', coalesce(
          (
            SELECT jsonb_agg(
              jsonb_build_object('key', g.category, 'count', g.cnt)
              ORDER BY g.cnt DESC, g.category
            )
            FROM (
              SELECT coalesce(nullif(btrim(category), ''), 'other') AS category, count(*)::int AS cnt
              FROM scoped_risks
              GROUP BY 1
            ) g
          ),
          '[]'::jsonb
        ),
        'payments', coalesce(
          (
            SELECT jsonb_agg(
              jsonb_build_object(
                'key', g.payment_mode || ':' || g.payment_method,
                'payment_mode', g.payment_mode,
                'payment_method', g.payment_method,
                'count', g.cnt
              ) ORDER BY g.cnt DESC, g.payment_mode, g.payment_method
            )
            FROM (
              SELECT
                coalesce(nullif(btrim(payment_mode), ''), 'cod') AS payment_mode,
                coalesce(nullif(btrim(payment_method), ''), 'cash') AS payment_method,
                count(*)::int AS cnt
              FROM scoped_orders
              GROUP BY 1, 2
            ) g
          ),
          '[]'::jsonb
        ),
        'vehicles', coalesce(
          (
            SELECT jsonb_agg(
              jsonb_build_object('key', g.vehicle_type, 'count', g.cnt)
              ORDER BY g.cnt DESC, g.vehicle_type
            )
            FROM (
              SELECT vehicle_type, count(*)::int AS cnt
              FROM fleet_live
              WHERE approval_status = 'approved'
              GROUP BY 1
            ) g
          ),
          '[]'::jsonb
        )
      ),
      'top_cargo', coalesce(
        (
          SELECT jsonb_agg(
            jsonb_build_object('key', g.cat, 'count', g.cnt)
            ORDER BY g.cnt DESC, g.cat
          )
          FROM (
            SELECT coalesce(nullif(btrim(item_category), ''), 'unclassified') AS cat, count(*)::int AS cnt
            FROM scoped_orders
            GROUP BY 1
            ORDER BY cnt DESC, 1
            LIMIT 5
          ) g
        ),
        '[]'::jsonb
      ),
      'reviews_summary', jsonb_build_object(
        'avg_rating', (
          SELECT round(avg(r.rating)::numeric, 2)
          FROM public.reviews r
          WHERE r.direction = 'customer_to_driver'
            AND (v_start IS NULL OR r.created_at >= v_start)
        ),
        'total_reviews', (
          SELECT count(*)::int
          FROM public.reviews r
          WHERE r.direction = 'customer_to_driver'
            AND (v_start IS NULL OR r.created_at >= v_start)
        ),
        'low_rating_1_3', (
          SELECT count(*)::int
          FROM public.reviews r
          WHERE r.direction = 'customer_to_driver'
            AND r.rating BETWEEN 1 AND 3
            AND (v_start IS NULL OR r.created_at >= v_start)
        ),
        'pending_review_cases', (
          SELECT count(*)::int
          FROM private.review_cases rc
          WHERE rc.state <> 'closed'
        )
      ),
      'map_data', jsonb_build_object(
        'orders', coalesce(
          (
            SELECT jsonb_agg(
              jsonb_build_object(
                'id', o.id,
                'code', o.tracking_code,
                'status', o.status,
                'lat', o.pickup_lat,
                'lng', o.pickup_lng,
                'created_at', o.created_at,
                'late', (o.is_delivered_late OR o.is_active_overdue),
                'driver_code', o.driver_code,
                'item_category', coalesce(nullif(btrim(o.item_category), ''), 'unclassified')
              ) ORDER BY o.created_at DESC
            )
            FROM (
              SELECT * FROM scoped_orders ORDER BY created_at DESC LIMIT 500
            ) o
          ),
          '[]'::jsonb
        ),
        'drivers', coalesce(
          (
            SELECT jsonb_agg(
              jsonb_build_object(
                'id', f.id,
                'code', f.code,
                'lat', f.lat,
                'lng', f.lng,
                'gps_at', f.gps_at,
                'busy', f.busy,
                'ready', f.ready,
                'vehicle_type', f.vehicle_type
              )
            )
            FROM fleet_live f
            WHERE f.approval_status = 'approved'
              AND f.has_fresh_gps_3m
          ),
          '[]'::jsonb
        ),
        'tickets', coalesce(
          (
            SELECT jsonb_agg(
              jsonb_build_object(
                'id', t.id,
                'order_id', t.order_id,
                'code', t.code,
                'subject', t.subject,
                'status', t.status,
                'priority', t.priority,
                'lat', t.lat,
                'lng', t.lng,
                'created_at', t.created_at,
                'due_at', t.response_due_at,
                'responded_at', t.first_response_at,
                'overdue', t.is_sla_overdue
              ) ORDER BY t.created_at DESC
            )
            FROM scoped_tickets t
            WHERE NOT t.is_auto
          ),
          '[]'::jsonb
        )
      ),
      'realtime_feed', coalesce(
        (
          SELECT jsonb_agg(to_jsonb(f) ORDER BY f.at DESC)
          FROM (
            SELECT * FROM feed_union ORDER BY at DESC LIMIT 30
          ) f
        ),
        '[]'::jsonb
      ),
      'alerts', coalesce(
        (
          SELECT jsonb_agg(
            to_jsonb(a)
            ORDER BY
              a.is_auto ASC,
              CASE a.severity
                WHEN 'critical' THEN 0
                WHEN 'high' THEN 1
                WHEN 'warning' THEN 2
                ELSE 3
              END,
              a.at DESC
          )
          FROM (
            SELECT * FROM alert_items LIMIT 40
          ) a
        ),
        '[]'::jsonb
      )
    )
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.support_dashboard_snapshot(
  p_range text DEFAULT 'all'
)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT private.support_dashboard_snapshot(p_range);
$$;

REVOKE ALL ON FUNCTION private.is_automatic_monitoring_ticket(public.support_tickets)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.normalize_vehicle_type(text)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.support_dashboard_snapshot(text)
  FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.support_dashboard_snapshot(text)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION private.support_dashboard_snapshot(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.support_dashboard_snapshot(text) TO authenticated;

COMMENT ON FUNCTION public.support_dashboard_snapshot(text) IS
  'Support-only read-only Command Center snapshot (range: today|7d|30d|all). No PII exposed.';
