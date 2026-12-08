import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';

// Run with the path to the installed @electric-sql/pglite/dist/index.js.
const { PGlite } = await import(pathToFileURL(process.argv[2]).href);
const db = new PGlite();
const uuid = n => `00000000-0000-0000-0000-${String(n).padStart(12, '0')}`;
const [owner, employee, foreign, order, otherOrder, member, otherMember] =
  [1, 2, 3, 4, 5, 6, 7].map(uuid);

await db.exec(`
  create role anon;
  create role authenticated;
  create role service_role;
  create schema private;
  create schema auth;
  grant usage on schema private, auth to authenticated;
  create function auth.uid() returns uuid language sql stable as
    'select nullif(current_setting(''request.jwt.claim.sub'', true), '''')::uuid';
  create function private.business_owner(p_actor uuid) returns uuid language sql stable
    as 'select case when p_actor in (''${owner}'', ''${foreign}'') then p_actor
      when p_actor = ''${employee}'' then ''${owner}''::uuid end';
  create function private.get_business_workspace() returns jsonb language sql stable
    as 'select jsonb_build_object(''owner_id'', auth.uid(), ''is_owner'', true, ''members'', ''[]''::jsonb)';
  create table public.users(id uuid primary key, full_name text);
  create table public.orders(
    id uuid primary key, business_owner_id uuid, customer_id uuid,
    driver_id uuid, tracking_code text, created_by_user_id uuid, status text,
    actual_delivered_at timestamptz
  );
  create table public.customer_wallet_transactions(
    id uuid primary key, customer_id uuid, order_id uuid, payment_session_id uuid,
    transaction_type text, created_at timestamptz, metadata jsonb
  );
  create table public.business_audit_events(
    id uuid primary key, owner_id uuid, order_id uuid, transaction_id uuid,
    membership_id uuid, event_type text, actor_name text, created_at timestamptz, details jsonb
  );
  create table public.business_memberships(
    id uuid primary key, owner_id uuid, member_id uuid, invited_email text,
    status text, created_at timestamptz, updated_at timestamptz
  );
  create table public.support_tickets(order_id uuid, requester_id uuid);
  insert into public.users values ('${employee}', 'Nguyễn Mai');
  insert into public.orders values
    ('${order}', '${owner}', '${employee}', null, 'GH-10647', '${employee}', 'delivered', now()),
    ('${otherOrder}', '${foreign}', '${foreign}', null, 'GH-10648', '${foreign}', 'pending', null);
  insert into public.business_memberships values
    ('${member}', '${owner}', '${employee}', 'mai@example.test', 'declined', now(), now()),
    ('${otherMember}', '${foreign}', null, 'other@example.test', 'pending', now(), now());
  insert into public.business_audit_events values
    ('${uuid(8)}', '${owner}', '${order}', null, '${member}', 'membership_decline',
      'Nguyễn Mai', '2026-12-06 01:00Z', '{"email":"mai@example.test"}');
  insert into public.customer_wallet_transactions values
    ('${uuid(9)}', '${owner}', '${order}', null, 'delivery_fee_payment', '2026-12-06 01:00Z', '{}'),
    ('${uuid(10)}', '${foreign}', '${otherOrder}', null, 'delivery_fee_payment', '2026-12-06 01:00Z', '{}');
  insert into public.customer_wallet_transactions
    select ('00000000-0000-0000-0000-' || lpad(n::text,12,'0'))::uuid,
      '${owner}', '${order}', null, 'delivery_fee_refund', '2026-12-06 02:00Z', '{}'::jsonb
    from generate_series(100,151) as n;
`);

const migration = await readFile(process.argv[3], 'utf8');
await db.exec(migration);
await db.exec(`
  create trigger order_context before insert on public.support_tickets
    for each row execute function private.guard_support_ticket_order_context();
  grant insert on public.support_tickets to authenticated;
`);

async function login(id) {
  await db.exec('reset role');
  await db.query("select set_config('request.jwt.claim.sub', $1, false)", [id]);
  await db.exec('set role authenticated');
}

async function records(kind, term = null, type = null, orderId = null, offset = 0) {
  const result = await db.query(
    `select public.get_business_portal_records($1, '2026-12-06 00:00Z',
      '2026-12-07 00:00Z', $2, $3, $4, $5) as value`,
    [kind, term, type, orderId, offset],
  );
  return result.rows[0].value;
}

await login(owner);
assert.deepEqual((await records('transactions', 'thanh toan gh10647')).rows.map(row => row.id), [uuid(9)]);
assert.deepEqual((await records('transactions', 'nguyen mai', 'delivery_fee_refund', order, 50)).rows.map(row => row.id), [uuid(101), uuid(100)]);
assert.deepEqual(await records('transactions', null, null, otherOrder), { rows: [], has_more: false });
assert.equal((await records('audit', 'tu choi mai@example.test')).rows[0].id, uuid(8));

const profile = await db.query('select public.get_business_portal_member($1) as value', [member]);
assert.equal(profile.rows[0].value.events[0].event_type, 'membership_decline');
assert.equal((await db.query('select public.get_business_portal_member($1) as value', [otherMember])).rows[0].value, null);
assert.equal((await db.query('select public.get_business_portal_workspace() as value')).rows[0].value.members[0].status, 'declined');

await db.query('insert into public.support_tickets values ($1, $2)', [order, owner]);
await assert.rejects(
  db.query('insert into public.support_tickets values ($1, $2)', [otherOrder, owner]),
  (error) => error.code === '23514',
);
await db.exec('reset role');
await db.query("update public.orders set actual_delivered_at = now() - interval '168 hours' where id = $1", [order]);
await login(owner);
await assert.rejects(
  db.query('insert into public.support_tickets values ($1, $2)', [order, owner]),
  (error) => error.message === 'CUSTOMER_ORDER_FEEDBACK_EXPIRED',
);
await login(employee);
await assert.rejects(records('transactions'), error => error.code === '42501');
await db.exec('reset role; set role anon');
await assert.rejects(records('transactions'), error => error.code === '42501');

await db.close();
console.log('Business portal management SQL checks passed.');
