begin;

alter table private.manual_backup_jobs
  alter column requested_by drop not null,
  add column scheduled_for timestamptz,
  add column failure_code text,
  add constraint manual_backup_has_origin check (
    (requested_by is not null) <> (scheduled_for is not null)
  );

create table private.backup_schedule (
  singleton boolean primary key default true check (singleton),
  enabled boolean not null default false,
  frequency text not null default 'daily' check (frequency in ('daily', 'weekly', 'monthly')),
  minute_of_day integer not null default 120 check (minute_of_day between 0 and 1439),
  calendar_day integer check (
    (frequency = 'daily' and calendar_day is null) or
    (frequency = 'weekly' and calendar_day is not null and calendar_day between 1 and 7) or
    (frequency = 'monthly' and calendar_day is not null and calendar_day between 1 and 31)
  ),
  next_run_at timestamptz,
  updated_at timestamptz not null default now(),
  updated_by uuid,
  worker_seen_at timestamptz,
  check (enabled = (next_run_at is not null))
);
insert into private.backup_schedule default values;
alter table private.backup_schedule enable row level security;
revoke all on private.backup_schedule from public, anon, authenticated;

create function private.next_backup_run(
  p_after timestamptz, p_frequency text, p_minute integer, p_day integer
) returns timestamptz
language plpgsql stable set search_path = ''
as $$
declare
  local_now timestamp := p_after at time zone 'Asia/Ho_Chi_Minh';
  local_date date := local_now::date;
  alarm interval := make_interval(mins => p_minute);
  month_start date;
  candidate timestamp;
begin
  case p_frequency
    when 'daily' then
      candidate := local_date + alarm;
      if candidate <= local_now then candidate := candidate + interval '1 day'; end if;
    when 'weekly' then
      candidate := local_date + ((p_day - extract(isodow from local_date)::int + 7) % 7) + alarm;
      if candidate <= local_now then candidate := candidate + interval '7 days'; end if;
    when 'monthly' then
      month_start := date_trunc('month', local_now)::date;
      candidate := least(month_start + (p_day - 1),
                         (month_start + interval '1 month - 1 day')::date) + alarm;
      if candidate <= local_now then
        month_start := (month_start + interval '1 month')::date;
        candidate := least(month_start + (p_day - 1),
                           (month_start + interval '1 month - 1 day')::date) + alarm;
      end if;
  end case;
  return candidate at time zone 'Asia/Ho_Chi_Minh';
end;
$$;

create function private.enqueue_due_backup() returns void
language plpgsql set search_path = ''
as $$
declare
  schedule private.backup_schedule%rowtype;
  current_time_at timestamptz := statement_timestamp();
begin
  select * into schedule from private.backup_schedule
  where singleton and enabled and next_run_at <= current_time_at
  for update;
  if not found then return; end if;

  insert into private.manual_backup_jobs(scheduled_for)
  values (schedule.next_run_at)
  on conflict ((true)) where status in ('queued', 'running') do nothing;
  if not found then return; end if;

  update private.backup_schedule
  set next_run_at = private.next_backup_run(
    current_time_at, schedule.frequency, schedule.minute_of_day, schedule.calendar_day
  )
  where singleton;
end;
$$;
revoke all on function private.next_backup_run(timestamptz,text,integer,integer),
  private.enqueue_due_backup() from public, anon, authenticated;

create function public.save_backup_schedule(
  p_enabled boolean, p_frequency text, p_minute integer, p_day integer,
  p_expected_updated_at timestamptz
) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.require_backup_admin();
  update private.backup_schedule
  set enabled = p_enabled, frequency = p_frequency, minute_of_day = p_minute,
      calendar_day = p_day, updated_by = auth.uid(), updated_at = clock_timestamp(),
      next_run_at = case
        when not p_enabled then null
        when (enabled, frequency, minute_of_day, calendar_day)
          is not distinct from (p_enabled, p_frequency, p_minute, p_day)
          then next_run_at
        else private.next_backup_run(clock_timestamp(), p_frequency, p_minute, p_day)
      end
  where singleton and updated_at = p_expected_updated_at;
  if not found then
    raise exception 'BACKUP_SCHEDULE_CHANGED' using errcode = 'PT409';
  end if;
end;
$$;

create function public.admin_backup_workspace() returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.require_backup_admin();
  return public.admin_backup_overview() || jsonb_build_object(
    'schedule', (select to_jsonb(s) - 'singleton' - 'updated_by' from private.backup_schedule s),
    'server_now', statement_timestamp(),
    'jobs', public.admin_manual_backups(),
    'last_completed', (select max(finished_at) from private.manual_backup_jobs where status = 'completed')
  );
end;
$$;
revoke all on function public.save_backup_schedule(boolean,text,integer,integer,timestamptz),
  public.admin_backup_workspace() from public, anon;
grant execute on function public.save_backup_schedule(boolean,text,integer,integer,timestamptz),
  public.admin_backup_workspace() to authenticated;

select cron.schedule('giaohang-backup-schedule', '* * * * *', 'select private.enqueue_due_backup()');
commit;
