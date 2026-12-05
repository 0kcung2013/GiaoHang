begin;

do $$
declare
  actor uuid;
  job bigint;
  result_code integer;
begin
  if has_function_privilege('anon','private.run_backup_schedule()','execute')
    or has_function_privilege('authenticated','private.run_backup_schedule()','execute') then
    raise exception 'Unexpected dispatch privilege';
  end if;
  if exists(select 1 from vault.secrets where name = 'backup_github_dispatch_token')
    or exists(select 1 from private.manual_backup_jobs where status in ('queued','running')) then
    raise exception 'Run this test in a staging project without a dispatch token or active backup';
  end if;
  select id into strict actor from public.users where role = 'admin' limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  update private.backup_schedule set enabled=false,next_run_at=null,
    github_repository='0kcung2013/giaohang-backup-runner',
    github_job_id=null,github_requested_at=null,github_attempts=0 where singleton;
  job := public.enqueue_manual_backup();
  perform private.run_backup_schedule();
  if public.admin_backup_workspace()->>'github_state' <> 'missing_token'
    or (select github_attempts from private.backup_schedule where singleton) <> 0 then
    raise exception 'Missing token state is wrong';
  end if;

  -- Exercise the actual HTTPS route with an intentionally invalid token.
  perform vault.create_secret('invalid-regression-test-token','backup_github_dispatch_token');
  perform private.run_backup_schedule();
  select github_response_status into result_code from private.backup_schedule where singleton;
  if result_code is null or result_code not in (401,403,404) then
    raise exception 'Expected a GitHub authentication refusal. Got %', result_code;
  end if;
  perform private.run_backup_schedule();
  if (select github_attempts from private.backup_schedule where singleton) <> 1
    or public.admin_backup_workspace()->>'github_state' <> 'dispatch_error' then
    raise exception 'Retry window or error state is wrong';
  end if;
  update private.backup_schedule set github_attempts=3,github_requested_at=now()-interval '11 minutes'
    where singleton;
  perform private.run_backup_schedule();
  if not exists(select 1 from private.manual_backup_jobs
    where id=job and status='failed' and failure_code='runner_unavailable') then
    raise exception 'Dispatch exceeded retry limit without failing';
  end if;
end;
$$;

rollback;
