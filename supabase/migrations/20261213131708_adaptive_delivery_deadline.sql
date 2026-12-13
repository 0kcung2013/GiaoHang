-- Keep the installed ETA validation rules, grants and signature intact.
-- Only the first successful forecast for an assignment sets its deadline.
DO $migration$
DECLARE
  original text := pg_get_functiondef(
    'public.commit_order_delivery_eta(uuid,uuid,text,timestamptz,timestamptz,timestamptz,jsonb)'::regprocedure);
  updated text;
BEGIN
  updated := replace(original,
    $old$(v_snapshot->>'initial_predicted_at')::timestamptz + interval '25 minutes'$old$,
    $new$(v_snapshot->>'initial_predicted_at')::timestamptz
      + make_interval(mins => least(15, greatest(5,
          ceil((v_snapshot->>'initial_total_minutes')::numeric * 0.30)))::integer)$new$);
  IF updated = original THEN
    RAISE EXCEPTION 'Unexpected ETA deadline expression';
  END IF;
  original := updated;
  updated := replace(original,
    'Hạn giao = ETA ban đầu + 25 phút; giữ nguyên khi khởi hành sớm.',
    'Hạn giao bằng ETA ban đầu cộng 30% thời lượng dự kiến, làm tròn lên trong khoảng 5 đến 15 phút.');
  IF updated = original THEN
    RAISE EXCEPTION 'Unexpected ETA audit message';
  END IF;
  EXECUTE updated;
END;
$migration$;
