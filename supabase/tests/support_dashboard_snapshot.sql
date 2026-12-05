-- Rollback-safe verification for public.support_dashboard_snapshot(p_range).
-- Run after applying 20261127063500_support_dashboard_snapshot.sql.
begin;
do $test$
declare
  r_all jsonb;
  r_today jsonb;
  staff uuid;
  actor uuid;
  feed_row jsonb;
begin
  -- 1) Anonymous must not execute.
  if has_function_privilege('anon', 'public.support_dashboard_snapshot(text)', 'EXECUTE') then
    raise exception 'Unexpected anonymous grant on support_dashboard_snapshot';
  end if;

  -- 2) Non-support user must be rejected with 42501.
  select id into actor from public.users where role = 'customer' limit 1;
  perform set_config(
    'request.jwt.claim.sub',
    coalesce(actor::text, '00000000-0000-0000-0000-000000000000'),
    true
  );
  begin
    perform public.support_dashboard_snapshot('all');
    raise exception 'Non-support actor could call support_dashboard_snapshot';
  exception when insufficient_privilege then null;
  end;

  -- 3) Enabled support staff can call for 'all' and 'today'.
  select id into staff
  from public.users
  where role = 'support' and private.account_enabled(id)
  limit 1;
  if staff is null then
    raise exception 'An enabled support fixture is required';
  end if;
  perform set_config('request.jwt.claim.sub', staff::text, true);

  -- Invalid range must fail with 22023.
  begin
    perform public.support_dashboard_snapshot('invalid_range');
    raise exception 'Invalid range was not rejected';
  exception when invalid_parameter_value then null;
  end;

  r_all := public.support_dashboard_snapshot('all');
  if not (r_all ?& array[
    'meta','kpis','overview','hourly','status_counts',
    'donuts','top_cargo','reviews_summary','map_data',
    'realtime_feed','alerts'
  ]) then
    raise exception 'Incomplete dashboard snapshot keys';
  end if;

  if jsonb_array_length(r_all->'hourly') <> 24 then
    raise exception 'Expected 24 hourly buckets, got %', jsonb_array_length(r_all->'hourly');
  end if;

  -- Verify PII fields are absent in realtime_feed.
  for feed_row in select * from jsonb_array_elements(r_all->'realtime_feed') loop
    if feed_row ?| array['phone','email','full_name','pickup_address','delivery_address','recipient_phone'] then
      raise exception 'PII field leaked in realtime_feed';
    end if;
  end loop;

  r_today := public.support_dashboard_snapshot('today');
  if (r_today->'meta'->>'range') <> 'today' then
    raise exception 'Range echo mismatch';
  end if;
end $test$;
rollback;
