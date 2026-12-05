-- Rollback-safe verification: Admin Digital Twin reads the shared snapshot RPC.
-- Run after applying 20261128034000_admin_digital_twin_snapshot_access.sql.
begin;
do $test$
declare
  admin_id uuid;
  customer_id uuid;
  r jsonb;
begin
  -- 1) Anonymous still must not execute.
  if has_function_privilege('anon', 'public.support_dashboard_snapshot(text)', 'EXECUTE') then
    raise exception 'Unexpected anonymous grant on support_dashboard_snapshot';
  end if;

  -- 2) Customer is still rejected with 42501.
  select id into customer_id from public.users where role = 'customer' limit 1;
  perform set_config(
    'request.jwt.claim.sub',
    coalesce(customer_id::text, '00000000-0000-0000-0000-000000000000'),
    true
  );
  begin
    perform public.support_dashboard_snapshot('all');
    raise exception 'Customer could call support_dashboard_snapshot';
  exception when insufficient_privilege then null;
  end;

  -- 3) Enabled Admin can read the same payload contract.
  select id into admin_id
  from public.users
  where role = 'admin' and private.account_enabled(id)
  limit 1;
  if admin_id is null then
    raise exception 'An enabled admin fixture is required';
  end if;
  perform set_config('request.jwt.claim.sub', admin_id::text, true);

  r := public.support_dashboard_snapshot('all');
  if not (r ?& array[
    'meta','kpis','overview','hourly','status_counts',
    'donuts','top_cargo','reviews_summary','map_data',
    'realtime_feed','alerts'
  ]) then
    raise exception 'Incomplete dashboard snapshot keys for Admin';
  end if;

  -- 4) Admin metrics RPCs used by the twin remain callable by Admin.
  perform public.case_management_dashboard();
  perform public.admin_dashboard_stats();
end $test$;
rollback;
