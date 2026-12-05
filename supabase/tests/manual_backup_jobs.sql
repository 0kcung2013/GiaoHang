begin;
do $$
declare actor uuid; job bigint; total int;
begin
 if has_function_privilege('anon','public.enqueue_manual_backup()','execute') then raise exception 'anon grant'; end if;
 begin
 perform public.enqueue_manual_backup();
 raise exception 'unexpected enqueue';
 exception when insufficient_privilege then null; end;
 select id into strict actor from public.users where role='admin' limit 1;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 job := public.enqueue_manual_backup();
 if job <> public.enqueue_manual_backup() then raise exception 'duplicate job'; end if;
 begin
 perform public.request_source_backup_restore(job,'pending test','manual');
 raise exception 'queued accepted';
 exception when raise_exception then if sqlerrm <> 'BACKUP_UNAVAILABLE' then raise; end if; end;
 update private.manual_backup_jobs set status='completed', started_at=now(),finished_at=now(),bytes=128,sha256=repeat('a',64) where id=job;
 perform public.request_source_backup_restore(job,'test','manual');
 perform public.request_source_backup_restore(job,'retry','manual');
 select count(*) into total from private.backup_restore_requests where source='manual' and backup_id=job;
 if total<>1 then raise exception 'duplicate request'; end if;
end $$;
rollback;
