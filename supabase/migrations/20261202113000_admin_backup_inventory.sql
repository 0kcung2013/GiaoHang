begin;
create table private.backup_inventory (
 singleton boolean primary key default true check(singleton),
 synced_at timestamptz not null default now(),
 backups jsonb not null check(jsonb_typeof(backups)='array')
);
create table private.backup_restore_requests (
 id uuid primary key default gen_random_uuid(),
 backup_id bigint not null,
 backup_at timestamptz not null,
 requested_by uuid not null,
 requested_at timestamptz not null default now(),
 reason text not null check(length(btrim(reason)) between 1 and 500),
 status text not null default 'pending' check(status in ('pending','verified','completed','declined')),
 verified_at timestamptz,
 outcome text
);
create unique index backup_restore_open on private.backup_restore_requests(backup_id) where status in ('pending','verified');
create index backup_restore_recent on private.backup_restore_requests(requested_at desc);
alter table private.backup_inventory enable row level security;
alter table private.backup_restore_requests enable row level security;
revoke all on private.backup_inventory,private.backup_restore_requests from public,anon,authenticated;

create function public.sync_backup_inventory(p_backups jsonb) returns void
language sql security definer set search_path='' as $$
 insert into private.backup_inventory(backups) values(p_backups)
 on conflict(singleton) do update set backups=excluded.backups,synced_at=now();
$$;
revoke all on function public.sync_backup_inventory(jsonb) from public,anon,authenticated;
grant execute on function public.sync_backup_inventory(jsonb) to service_role;

create function private.require_backup_admin() returns void language plpgsql security invoker set search_path='' as $$
begin
 if not exists(select 1 from public.users where id=auth.uid() and role='admin') then
 raise insufficient_privilege using message='ADMIN_REQUIRED';
 end if;
end $$;
revoke all on function private.require_backup_admin() from public,anon,authenticated;

create function public.admin_backup_overview() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 perform private.require_backup_admin();
 return jsonb_build_object('inventory',(select to_jsonb(i) from private.backup_inventory i),
 'requests',coalesce((select jsonb_agg(to_jsonb(r) order by r.requested_at desc) from
 (select * from private.backup_restore_requests order by requested_at desc limit 100) r),'[]'::jsonb),
 'last_verified',(select max(verified_at) from private.backup_restore_requests));
end $$;
create function public.request_backup_restore(p_id bigint,p_reason text) returns void language plpgsql security definer set search_path='' as $$
declare target_time timestamptz;
begin
 perform private.require_backup_admin();
 select b.inserted_at into target_time from private.backup_inventory i
 cross join lateral jsonb_to_recordset(i.backups) as b(id bigint,status text,inserted_at timestamptz)
 where b.id=p_id and b.status='COMPLETED' and i.synced_at > now()-interval '2 hours';
 if target_time is null then raise exception 'BACKUP_UNAVAILABLE'; end if;
 insert into private.backup_restore_requests(backup_id,backup_at,requested_by,reason)
 values(p_id,target_time,auth.uid(),btrim(p_reason))
 on conflict(backup_id) where status in ('pending','verified') do nothing;
end $$;
revoke all on function public.admin_backup_overview(),public.request_backup_restore(bigint,text) from public,anon;
grant execute on function public.admin_backup_overview(),public.request_backup_restore(bigint,text) to authenticated;
commit;
