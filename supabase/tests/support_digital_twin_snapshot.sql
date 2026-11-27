begin;
do $test$
declare r jsonb; staff uuid; actor uuid;
begin
  if has_function_privilege('anon','public.support_digital_twin_snapshot()','EXECUTE') then
    raise exception 'Unexpected anonymous grant';
  end if;
  select id into actor from public.users where role='customer' limit 1;
  perform set_config('request.jwt.claim.sub',coalesce(actor::text,'00000000-0000-0000-0000-000000000000'),true);
  begin
    perform public.support_digital_twin_snapshot();
    raise exception 'Non-support actor could access fleet';
  exception when insufficient_privilege then null;
  end;
  select id into staff from public.users where role='support' and private.account_enabled(id) limit 1;
  if staff is null then raise exception 'An enabled support fixture is required'; end if;
  perform set_config('request.jwt.claim.sub',staff::text,true);
  r:=public.support_digital_twin_snapshot();
  if not (r ?& array['at','fleet','orders','cases','flow']) then raise exception 'Incomplete snapshot'; end if;
  if exists(select 1 from jsonb_array_elements(r->'fleet') f
    where f-array['id','lat','lng','busy','gps_at','ready'] <> '{}'::jsonb) then
    raise exception 'Unexpected driver fields';
  end if;
  if exists(select 1 from public.drivers d
    where d.is_available and d.approval_status='approved' and private.account_enabled(d.user_id)
    and not exists(select 1 from jsonb_array_elements(r->'fleet') f where f->>'id'=d.user_id::text)) then
    raise exception 'Online driver missing from fleet';
  end if;
  if exists(select 1 from jsonb_array_elements(r->'fleet') f
    where f->>'ready' is null or ((f->>'ready')::boolean and (
      (f->>'busy')::boolean or f->>'lat' is null or f->>'lng' is null or f->>'gps_at' is null or
      (f->>'gps_at')::timestamptz not between (r->>'at')::timestamptz-interval '3 minutes' and (r->>'at')::timestamptz+interval '5 seconds'))) then
    raise exception 'Invalid ready flag';
  end if;
end $test$;
rollback;
