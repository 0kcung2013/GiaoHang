CREATE FUNCTION private.notify_admin_goods_recovery_appeal(
  p_case public.driver_goods_recoveries
) RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = '' AS $$
  INSERT INTO public.notifications(user_id, title, body, type, order_id, goods_recovery_id)
  SELECT u.id, notice.title, notice.body, 'system', p_case.order_id, p_case.id
  FROM public.users u
  CROSS JOIN LATERAL (
    SELECT
      CASE WHEN p_case.appeal_reviewed_at IS NULL
        THEN 'Tài xế vừa gửi kháng cáo truy thu'
        ELSE 'Kháng cáo truy thu chờ Admin duyệt'
      END AS title,
      'Đơn ' || p_case.tracking_code || CASE WHEN p_case.appeal_reviewed_at IS NULL
        THEN ' · CSKH đang chờ đối chiếu bằng chứng.'
        ELSE ' · CSKH đã gửi đề xuất để Admin xem xét.'
      END AS body
  ) AS notice
  WHERE p_case.appeal_state = 'pending'
    AND u.role = 'admin'
    AND NOT private.account_disabled_at(u.id, statement_timestamp())
    AND NOT EXISTS (
      SELECT 1 FROM public.notifications n
      WHERE n.goods_recovery_id = p_case.id AND n.user_id = u.id AND n.title = notice.title
    );
$$;

CREATE FUNCTION private.notify_admin_goods_recovery_appeal_change()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  PERFORM private.notify_admin_goods_recovery_appeal(NEW);
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION private.notify_admin_goods_recovery_appeal(public.driver_goods_recoveries),
  private.notify_admin_goods_recovery_appeal_change() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER notify_admin_goods_recovery_appeal_change
AFTER UPDATE OF appeal_state, appeal_reviewed_at ON public.driver_goods_recoveries
FOR EACH ROW WHEN (
  NEW.appeal_state = 'pending'
  AND (OLD.appeal_state IS DISTINCT FROM NEW.appeal_state
    OR (OLD.appeal_reviewed_at IS NULL AND NEW.appeal_reviewed_at IS NOT NULL))
)
EXECUTE FUNCTION private.notify_admin_goods_recovery_appeal_change();

-- Give existing pending appeals their current-stage notice using the same rules.
DO $$
BEGIN
  PERFORM private.notify_admin_goods_recovery_appeal(c)
  FROM public.driver_goods_recoveries c
  WHERE c.appeal_state = 'pending';
END;
$$;
