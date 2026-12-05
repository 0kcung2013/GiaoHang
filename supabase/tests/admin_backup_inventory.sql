begin;
do $$
declare actor uuid; count_open int;
begin
 if has_function_privilege('anon','public.admin_backup_overview()','execute') or
 has_function_privilege('authenticated','public.sync_backup_inventory(jsonb)','execute') then
 raise exception 'Unexpected RPC grant'; end if;
 begin
 perform public.admin_backup_overview();
 raise exception 'Missing role check';
 exception when insufficient_privilege then null; end;
 select id into strict actor from public.users where role='admin' limit 1;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform public.sync_backup_inventory('[{"id":-77131,"status":"COMPLETED","inserted_at":"2026-01-01T00:00:00Z"}]');
 perform public.request_backup_restore(-77131,'Regression');
 perform public.request_backup_restore(-77131,'Retry');
 select count(*) into count_open from private.backup_restore_requests where backup_id=-77131;
 if count_open <> 1 then raise exception 'Duplicate restore'; end if;
 update private.backup_inventory set synced_at=now()-interval '3 hours';
 begin
 perform public.request_backup_restore(-77131,'Stale inventory');
 raise exception 'Stale record accepted';
 exception when raise_exception then if sqlerrm <> 'BACKUP_UNAVAILABLE' then raise; end if; end;
end $$;
rollback;
