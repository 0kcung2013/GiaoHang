-- A captured pickup advance can already have reduced the driver's wallet.
-- Require the existing settlement flow to record the customer credit or refund
-- before finalizing a recovery that would otherwise collect that amount twice.
CREATE FUNCTION private.guard_unreconciled_goods_recovery_advance()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE
  unrefunded_advance bigint;
BEGIN
  SELECT coalesce(sum(CASE
    WHEN w.transaction_type='cod_advance_capture' THEN w.amount
    WHEN w.transaction_type='cod_release' AND w.held_delta=0 THEN -greatest(w.available_delta,0)
    ELSE 0 END),0)
  INTO unrefunded_advance
  FROM public.driver_wallet_transactions w
  WHERE w.order_id=NEW.order_id AND w.driver_id=NEW.driver_id AND w.status='completed'
    AND w.transaction_type IN ('cod_advance_capture','cod_release');

  IF least(NEW.loss_amount,unrefunded_advance)>NEW.covered_amount THEN
    RAISE EXCEPTION 'RECOVERY_ADVANCE_UNRECONCILED' USING ERRCODE='22023';
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.guard_unreconciled_goods_recovery_advance() FROM PUBLIC,anon,authenticated;

CREATE TRIGGER goods_recoveries_reconcile_pickup_advance
BEFORE UPDATE OF approved_at ON public.driver_goods_recoveries
FOR EACH ROW WHEN (OLD.approved_at IS NULL AND NEW.approved_at IS NOT NULL)
EXECUTE FUNCTION private.guard_unreconciled_goods_recovery_advance();
