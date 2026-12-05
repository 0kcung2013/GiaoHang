begin;
create table private.manual_backup_jobs (
 id bigint generated always as identity primary key,
 requested_by uuid not null,
 requested_at timestamptz not null default now(),
 started_at timestamptz, finished_at timestamptz,
 status text not null default 'queued' check(status in ('queued','running','completed','failed')),
 bytes bigint check(bytes>0), sha256 text check(sha256 ~ '^[0-9a-f]{64}$'),
 check(status <> 'completed' or (bytes is not null and sha256 is not null))
);
create unique index manual_backup_one_active on private.manual_backup_jobs ((true)) where status in ('queued','running');
alter table private.manual_backup_jobs enable row level security;
revoke all on private.manual_backup_jobs from public, anon, authenticated;
alter table private.backup_restore_requests add column source text not null default 'supabase' check(source in ('supabase','manual'));
drop index private.backup_restore_open;
create unique index backup_restore_open_source on private.backup_restore_requests(source,backup_id) where status in ('pending','verified');

create function public.enqueue_manual_backup() returns bigint language plpgsql security definer set search_path='' as $$
declare job bigint;
begin
 perform private.require_backup_admin();
 insert into private.manual_backup_jobs(requested_by) values(auth.uid())
 on conflict ((true)) where status in ('queued','running') do update set status=manual_backup_jobs.status
 returning id into job;
 return job;
end $$;
create function public.admin_manual_backups() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.require_backup_admin();
 return coalesce((select jsonb_agg(to_jsonb(j) order by id desc) from
 (select * from private.manual_backup_jobs order by id desc limit 100) j),'[]'::jsonb);
end $$;
create function public.request_source_backup_restore(p_id bigint,p_reason text,p_source text) returns void language plpgsql security definer set search_path='' as $$
declare target_time timestamptz;
begin
 perform private.require_backup_admin();
 if p_source='manual' then
 select started_at into target_time from private.manual_backup_jobs where id=p_id and status='completed';
 elsif p_source='supabase' then
 select b.inserted_at into target_time from private.backup_inventory i
 cross join lateral jsonb_to_recordset(i.backups) as b(id bigint,status text,inserted_at timestamptz)
 where b.id=p_id and b.status='COMPLETED' and i.synced_at > now()-interval '2 hours';
 end if;
 if target_time is null then raise exception 'BACKUP_UNAVAILABLE'; end if;
 insert into private.backup_restore_requests(source,backup_id,backup_at,requested_by,reason)
 values(p_source,p_id,target_time,auth.uid(),btrim(p_reason))
 on conflict(source,backup_id) where status in ('pending','verified') do nothing;
end $$;
create or replace function public.request_backup_restore(p_id bigint,p_reason text) returns void language sql security invoker set search_path='' as $$
 select public.request_source_backup_restore(p_id,p_reason,'supabase');
$$;
revoke all on function public.enqueue_manual_backup(), public.admin_manual_backups(),public.request_source_backup_restore(bigint,text,text) from public,anon;
grant execute on function public.enqueue_manual_backup(), public.admin_manual_backups(),public.request_source_backup_restore(bigint,text,text) to authenticated;
commit;
