-- One server-time snapshot. Fleet GPS is read only and never archived here.
create function private.support_digital_twin_snapshot()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  t timestamptz := statement_timestamp();
begin
  if not exists (
    select 1 from public.users u where u.id = auth.uid() and u.role = 'support'
      and private.account_enabled(u.id)
  ) then raise exception 'Support access required' using errcode = '42501'; end if;

  return (
    with jobs as materialized (
      select o.id, o.tracking_code as code, o.driver_id, o.status, o.pickup_lat as lat,
        o.pickup_lng as lng, o.created_at, o.driver_id is null as waiting
      from public.orders o
      where (o.driver_id is not null and o.status in
        ('assigned','picking_up','delivering','risk_hold','return_approved','returning'))
        or (o.driver_id is null and o.status in ('pending','confirmed')
          and o.payment_status in ('paid','not_required') and o.assignment_timed_out_at is null
          and o.assignment_expires_at > t)
    ), fleet as (
      select d.user_id as id, d.current_lat as lat, d.current_lng as lng,
        d.location_updated_at as gps_at, b.busy
      from public.drivers d
      cross join lateral (select exists(select 1 from jobs j where j.driver_id=d.user_id) as busy) b
      where b.busy or (d.approval_status='approved' and d.is_available
        and private.account_enabled(d.user_id)
        and (d.acceptance_locked_until is null or d.acceptance_locked_until<=t)
        and d.location_updated_at between t-interval '3 minutes' and t+interval '5 seconds'
        and d.current_lat is not null and d.current_lng is not null)
    ), cases as (
      select s.id, s.order_id, s.subject, o.tracking_code as code, o.pickup_lat as lat,
        o.pickup_lng as lng, s.created_at,
        case when s.first_response_at is null then s.response_due_at end as due
      from public.support_tickets s left join public.orders o on o.id=s.order_id
      where s.status in ('open','in_progress') and not (
        trim(s.subject) in ('Giám sát: thu hồi phân công','Giám sát: tìm tài xế thay thế')
        and s.assigned_to is null and s.first_response_at is null and s.risk_report_id is null
        and s.message like '%Chưa nhận hàng. Hệ thống thu hồi phân công và tìm tài xế thay thế.%'
        and not exists(select 1 from public.case_messages m where m.ticket_id=s.id and m.sender_role_snapshot <> 'system')
      )
    ), movements as (
      select o.pickup_lat as lat,o.pickup_lng as lng,o.created_at as at,'new' as kind
      from public.orders o where o.created_at between t-interval '30 minutes' and t
      union all
      select o.pickup_lat,o.pickup_lng,max(l.created_at),'accepted'
      from public.order_status_logs l join public.orders o on o.id=l.order_id
      where l.created_at between t-interval '30 minutes' and t and l.status='assigned'
        and l.title in ('Đã có tài xế nhận đơn','Đã phân công tài xế','ÄĂ£ cĂ³ tĂ i xáº¿ nháº­n Ä‘Æ¡n')
      group by o.id,o.pickup_lat,o.pickup_lng
    )
    select jsonb_build_object('at',t,
      'fleet',coalesce((select jsonb_agg(to_jsonb(f)) from fleet f),'[]'),
      'orders',coalesce((select jsonb_agg(to_jsonb(j)) from jobs j),'[]'),
      'cases',coalesce((select jsonb_agg(to_jsonb(c) order by due nulls last,created_at) from cases c),'[]'),
      'flow',coalesce((select jsonb_agg(to_jsonb(m)) from movements m),'[]'))
  );
end $$;
create function public.support_digital_twin_snapshot() returns jsonb
language sql stable security invoker set search_path='' as $$
  select private.support_digital_twin_snapshot()
$$;
revoke all on function private.support_digital_twin_snapshot(), public.support_digital_twin_snapshot() from public, anon;
grant execute on function private.support_digital_twin_snapshot(), public.support_digital_twin_snapshot() to authenticated;
