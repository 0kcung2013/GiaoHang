ALTER TABLE public.driver_goods_recoveries ADD COLUMN appeal_reviewed_at timestamptz;

CREATE FUNCTION public.review_goods_recovery_appeal(
  p_order uuid,p_version integer,p_outcome text,p_reason text,
  p_due bigint DEFAULT NULL,p_points integer DEFAULT NULL,p_days integer DEFAULT NULL
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE
  actor uuid := (SELECT auth.uid());
  item public.driver_goods_recoveries%ROWTYPE;
  note text := nullif(btrim(p_reason),'');
  reviewed_at timestamptz;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.users u WHERE u.id=actor AND u.role='support') THEN
    RAISE EXCEPTION 'RECOVERY_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  PERFORM 1 FROM public.orders WHERE id=p_order FOR UPDATE;
  SELECT * INTO item FROM public.driver_goods_recoveries WHERE order_id=p_order FOR UPDATE;
  IF NOT FOUND OR item.appeal_state IS DISTINCT FROM 'pending' THEN
    RAISE EXCEPTION 'RECOVERY_NOT_ALLOWED' USING ERRCODE='42501';
  END IF;
  IF item.version IS DISTINCT FROM p_version THEN
    RAISE EXCEPTION 'RECOVERY_CHANGED' USING ERRCODE='40001';
  END IF;
  IF p_outcome IS NULL OR p_outcome NOT IN ('upheld','reduced','revoked')
    OR note IS NULL OR length(note)>2000 THEN
    RAISE EXCEPTION 'RECOVERY_APPEAL_REVIEW_INVALID' USING ERRCODE='22023';
  END IF;
  IF p_outcome='reduced' AND (p_due IS NULL OR p_due NOT BETWEEN 0 AND item.amount_due
    OR p_points IS NULL OR p_points NOT BETWEEN 0 AND item.points
    OR p_days IS NULL OR p_days NOT BETWEEN 0 AND item.lock_days
    OR (p_due,p_points,p_days) IS NOT DISTINCT FROM (item.amount_due,item.points,item.lock_days)) THEN
    RAISE EXCEPTION 'RECOVERY_REDUCTION_INVALID' USING ERRCODE='22023';
  END IF;
  reviewed_at := clock_timestamp();
  INSERT INTO private.driver_goods_recovery_events(recovery_id,actor_id,action,created_at,detail)
  VALUES(item.id,actor,'appeal_review',reviewed_at,jsonb_build_object(
    'outcome',p_outcome,'reason',note,'due',p_due,'points',p_points,'days',p_days
  ));
  UPDATE public.driver_goods_recoveries SET appeal_reviewed_at=reviewed_at,
    updated_at=reviewed_at,version=version+1 WHERE id=item.id;
END;
$$;

CREATE FUNCTION private.guard_goods_recovery_appeal_decision()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
BEGIN
  IF OLD.appeal_reviewed_at IS NULL THEN
    RAISE EXCEPTION 'RECOVERY_APPEAL_REVIEW_REQUIRED' USING ERRCODE='22023';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER goods_recoveries_require_staff_review
BEFORE UPDATE OF appeal_state ON public.driver_goods_recoveries
FOR EACH ROW WHEN (OLD.appeal_state='pending' AND NEW.appeal_state IN ('upheld','reduced','revoked'))
EXECUTE FUNCTION private.guard_goods_recovery_appeal_decision();

REVOKE ALL ON FUNCTION private.guard_goods_recovery_appeal_decision() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.review_goods_recovery_appeal(uuid,integer,text,text,bigint,integer,integer) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.review_goods_recovery_appeal(uuid,integer,text,text,bigint,integer,integer) TO authenticated;
