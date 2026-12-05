begin;

create extension if not exists http with schema extensions;

alter table private.backup_schedule
  add column github_repository text check (
    github_repository is null or github_repository ~ '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$'
  ),
  add column github_job_id bigint,
  add column github_attempts integer not null default 0,
  add column github_response_status integer,
  add column github_requested_at timestamptz;

create function private.run_backup_schedule() returns void
language plpgsql set search_path = ''
as $$
declare
  settings private.backup_schedule%rowtype;
  job_id bigint;
  response_status integer;
  dispatch_token text;
begin
  select * into strict settings from private.backup_schedule where singleton;
  if settings.github_repository is not null and exists (
    select 1 from private.manual_backup_jobs
    where status = 'running' and started_at < now() - interval '5 minutes'
  ) and coalesce(settings.worker_seen_at, '-infinity') < now() - interval '5 minutes'
    and pg_try_advisory_xact_lock(732604019) then
    update private.manual_backup_jobs set status = 'failed',
      finished_at = now(), failure_code = 'interrupted'
    where status = 'running';
  end if;

  perform private.enqueue_due_backup();
  if settings.github_repository is null then return; end if;

  select id into job_id from private.manual_backup_jobs where status = 'queued';
  if job_id is null then return; end if;

  select * into strict settings from private.backup_schedule where singleton for update;
  if settings.github_repository is null or (
    settings.github_job_id = job_id and settings.github_requested_at > now() - interval '10 minutes'
  ) then return; end if;
  if settings.github_job_id = job_id and settings.github_attempts >= 3 then
    update private.manual_backup_jobs set status = 'failed', finished_at = now(),
      failure_code = 'runner_unavailable'
    where id = job_id and status = 'queued';
    return;
  end if;

  select decrypted_secret into dispatch_token from vault.decrypted_secrets
  where name = 'backup_github_dispatch_token';
  if nullif(dispatch_token, '') is null then return; end if;

  -- Keep the Authorization header out of the pg_net request table.
  begin
    perform set_config('http.curlopt_timeout_ms', '5000', true);
    select response.status into response_status
    from extensions.http((
      'POST',
      'https://api.github.com/repos/' || settings.github_repository ||
        '/actions/workflows/database-backup.yml/dispatches',
      array[
        extensions.http_header('Authorization', 'Bearer ' || dispatch_token),
        extensions.http_header('Accept', 'application/vnd.github+json'),
        extensions.http_header('X-GitHub-Api-Version', '2026-03-10'),
        extensions.http_header('User-Agent', 'GiaoHang-backup-cron')
      ],
      'application/json',
      jsonb_build_object('ref', 'main', 'inputs', jsonb_build_object('job_id', job_id::text))::text
    )::extensions.http_request) response;
  exception when others then
    response_status := 0;
  end;
  update private.backup_schedule set github_response_status = response_status,
    github_attempts = case when github_job_id = job_id then github_attempts + 1 else 1 end,
    github_job_id = job_id,
    github_requested_at = now() where singleton;
end;
$$;
revoke all on function private.run_backup_schedule() from public, anon, authenticated;

create or replace function public.admin_backup_workspace() returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_backup_admin();
  return public.admin_backup_overview() || jsonb_build_object(
    'schedule', (select to_jsonb(s) - 'singleton' - 'updated_by'
      from private.backup_schedule s),
    'github_state', (select case
      when s.github_repository is null then null
      when not exists (select 1 from vault.secrets where name = 'backup_github_dispatch_token')
        then 'missing_token'
      when s.github_response_status between 200 and 299 then 'accepted'
      when s.github_response_status is not null then 'dispatch_error'
      else 'configured'
      end
      from private.backup_schedule s),
    'server_now', statement_timestamp(),
    'jobs', public.admin_manual_backups(),
    'last_completed', (select max(finished_at) from private.manual_backup_jobs where status = 'completed')
  );
end;
$$;

select cron.schedule('giaohang-backup-schedule', '* * * * *', 'select private.run_backup_schedule()');
commit;
