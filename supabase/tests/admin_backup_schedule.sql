begin;

do $$
declare
  actor uuid;
  saved_at timestamptz;
  due_at timestamptz := now() - interval '3 minutes';
  queued_id bigint;
begin
  if private.next_backup_run('2026-12-02 18:00Z', 'daily', 120, null)
      <> '2026-12-02 19:00Z'::timestamptz
    or private.next_backup_run('2026-12-06 19:00Z', 'weekly', 120, 1)
      <> '2026-12-13 19:00Z'::timestamptz
    or private.next_backup_run('2028-02-01 00:00Z', 'monthly', 120, 31)
      <> '2028-02-28 19:00Z'::timestamptz
    or private.next_backup_run('2027-02-01 00:00Z', 'monthly', 120, 31)
      <> '2027-02-27 19:00Z'::timestamptz then
    raise exception 'Calendar calculation failed';
  end if;

  if has_function_privilege('anon', 'public.admin_backup_workspace()', 'execute')
    or has_function_privilege('authenticated', 'private.enqueue_due_backup()', 'execute') then
    raise exception 'Unexpected RPC privilege';
  end if;

  begin
    perform public.admin_backup_workspace();
    raise exception 'Missing admin check';
  exception when insufficient_privilege then null;
  end;

  select id into strict actor from public.users where role='admin' limit 1;
  perform set_config('request.jwt.claim.sub', actor::text, true);
  select updated_at into saved_at from private.backup_schedule where singleton for update;
  perform public.save_backup_schedule(true, 'daily', 120, null, saved_at);
  begin
    perform public.save_backup_schedule(false, 'weekly', 120, 1, saved_at);
    raise exception 'Stale edit succeeded';
  exception when sqlstate 'PT409' then null;
  end;

  if exists (select from private.manual_backup_jobs where status in ('queued', 'running')) then
    raise exception 'An actual backup is active. Retry the test after it finishes.';
  end if;

  perform public.enqueue_manual_backup();
  update private.backup_schedule set next_run_at = due_at where singleton;
  perform private.enqueue_due_backup();
  if (select next_run_at from private.backup_schedule where singleton) <> due_at then
    raise exception 'Due schedule was lost while a manual job was queued';
  end if;
  delete from private.manual_backup_jobs where status = 'queued';

  perform private.enqueue_due_backup();
  select id into strict queued_id from private.manual_backup_jobs where status = 'queued';
  perform private.enqueue_due_backup();
  if (select count(*) from private.manual_backup_jobs where scheduled_for = due_at) <> 1
     or (select next_run_at from private.backup_schedule where singleton) <= now()
     or public.enqueue_manual_backup() <> queued_id then
    raise exception 'Schedule did not advance or enqueue was not deduplicated';
  end if;
end;
$$;

rollback;
