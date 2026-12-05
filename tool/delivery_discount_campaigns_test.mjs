// Usage: node tool/delivery_discount_campaigns_test.mjs <pglite>/dist/index.js
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const { PGlite } = await import(pathToFileURL(resolve(process.argv[2])).href);
const db = new PGlite();
const uid = value => `00000000-0000-0000-0000-${String(value).padStart(12, '0')}`;
const [admin, first, second, employee, owner] = [1, 2, 3, 4, 5].map(uid);

try {
  await db.exec(`
    CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
    CREATE SCHEMA auth; CREATE SCHEMA private;
    GRANT USAGE ON SCHEMA private TO authenticated;
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
      SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
    $$;
    CREATE TABLE public.users (id uuid PRIMARY KEY, role text, customer_type text);
    CREATE TABLE public.orders (id uuid PRIMARY KEY);
    CREATE TABLE public.order_payment_sessions (id uuid PRIMARY KEY);
    CREATE FUNCTION private.account_enabled(actor uuid) RETURNS boolean
      LANGUAGE sql STABLE AS $$ SELECT actor IS NOT NULL $$;
    CREATE FUNCTION private.business_owner(actor uuid) RETURNS uuid
      LANGUAGE sql STABLE AS $$ SELECT CASE actor WHEN '${employee}'::uuid THEN '${owner}'::uuid END $$;
    INSERT INTO users VALUES ('${admin}', 'admin', null), ('${first}', 'customer', 'individual'),
       ('${second}', 'customer', 'individual'), ('${employee}', 'customer', 'individual'),
       ('${owner}', 'customer', 'business');
  `);
  await db.exec(await readFile(
    'supabase/migrations/20261202075032_delivery_discount_campaigns.sql', 'utf8',
  ));
  await db.exec(await readFile(
    'supabase/migrations/20261202081345_delivery_coupon_admin_edit_delete.sql', 'utf8',
  ));

  async function as(actor, task) {
    await db.exec(`SET ROLE authenticated; SET "request.jwt.claim.sub" = '${actor}';`);
    try {
      return await task();
    } finally {
      await db.exec('RESET ROLE;');
    }
  }
  async function quote(actor, code, fee) {
    return as(actor, async () => (await db.query(
      'SELECT public.quote_delivery_coupon($1, $2) AS quote', [code, fee],
    )).rows[0].quote);
  }
  const createSql = `SELECT public.create_delivery_coupon($1, $2, $3, $4, $5, $6,
    now() - interval '1 minute', now() + interval '1 day', $7, $8) AS id`;
  const create = (actor, values) => as(actor, async () =>
    (await db.query(createSql, values)).rows[0].id);
  const campaign = ['GIAO5K', 'fixed', 5000, null, 20000, 'all', 1, 1];
  await assert.rejects(create(first, campaign), /ADMIN_ROLE_REQUIRED/);
  await assert.rejects(as(first, () => db.query('SELECT public.list_delivery_coupons()')),
    /ADMIN_ROLE_REQUIRED/);
  await assert.rejects(as(first, () => db.query('SELECT * FROM private.delivery_coupons')),
    /permission denied/);
  const coupon = await create(admin, campaign);
  await assert.rejects(create(admin, campaign), /duplicate key/);
  assert.deepEqual(await quote(first, ' giao5k ', 20000),
    { code: 'GIAO5K', discount_amount: 5000 });
  await assert.rejects(quote(first, 'GIAO5K', 19999), /COUPON_MINIMUM_FEE/);

  const session = uid(20);
  await db.exec(`
    INSERT INTO order_payment_sessions VALUES ('${session}');
    INSERT INTO private.delivery_coupon_uses(coupon_id, beneficiary_id, payment_session_id,
      discount_amount, status, expires_at)
    VALUES ('${coupon}', '${first}', '${session}', 5000, 'reserved', now() + interval '15 minutes');
  `);
  await assert.rejects(quote(second, 'GIAO5K', 20000), /COUPON_EXHAUSTED/);
  await db.query("UPDATE private.delivery_coupon_uses SET expires_at = now() - interval '1 minute'");
  assert.equal((await quote(second, 'GIAO5K', 20000)).discount_amount, 5000);
  await as(admin, () => db.query('SELECT public.set_delivery_coupon_enabled($1, false)', [coupon]));
  await assert.rejects(quote(second, 'GIAO5K', 20000), /COUPON_PAUSED/);

  const business = await create(admin, ['SHOP20', 'percent', 20, 10000, 0, 'business', 10, 1]);
  await assert.rejects(quote(second, 'SHOP20', 80000), /COUPON_AUDIENCE_MISMATCH/);
  assert.equal((await quote(employee, 'SHOP20', 80000)).discount_amount, 10000);
  const order = uid(30);
  await db.exec(`
    INSERT INTO orders VALUES ('${order}');
    INSERT INTO private.delivery_coupon_uses(coupon_id, beneficiary_id, order_id, discount_amount, status)
    VALUES ('${business}', '${owner}', '${order}', 10000, 'used');
  `);
  await assert.rejects(quote(employee, 'SHOP20', 80000), /COUPON_CUSTOMER_LIMIT/);
  const rows = await as(admin, async () =>
    (await db.query('SELECT public.list_delivery_coupons() AS coupons')).rows[0].coupons);
  assert.deepEqual(rows.map(row => [row.code, row.used_count, row.reserved_count, row.discount_total]),
    [['SHOP20', 1, 0, 10000], ['GIAO5K', 0, 0, 0]]);
  assert(rows.every(row => row.has_usage_history));

  const getCoupon = id => as(admin, async () =>
    (await db.query('SELECT public.list_delivery_coupons() AS coupons')).rows[0].coupons
      .find(row => row.id === id));
  const update = (actor, row, code) => as(actor, () => db.query(`
    SELECT public.update_delivery_coupon($1, $2, $3, 'percent', 25, 9000, 10000,
      'individual', now() - interval '1 minute', now() + interval '2 days', 20, 2)
  `, [row.id, row.updated_at, code]));
  const remove = (actor, row) => as(actor, () => db.query(
    'SELECT public.delete_delivery_coupon($1, $2)', [row.id, row.updated_at],
  ));
  const disposable = await create(admin, ['EDIT5K', ...campaign.slice(1)]);
  const original = await getCoupon(disposable);
  assert.equal(original.has_usage_history, false);
  await assert.rejects(update(first, original, 'EDIT25'), /ADMIN_ROLE_REQUIRED/);
  await assert.rejects(remove(first, original), /ADMIN_ROLE_REQUIRED/);
  await assert.rejects(update(admin, original, 'GIAO5K'), /duplicate key/);
  await update(admin, original, ' edit25 ');
  const edited = await getCoupon(disposable);
  assert.equal(edited.code, 'EDIT25');
  assert.equal(edited.total_limit, 20);
  assert.equal(edited.per_customer_limit, 2);
  assert.equal((await quote(first, 'EDIT25', 20000)).discount_amount, 5000);
  await assert.rejects(update(admin, original, 'OLD'), /COUPON_CHANGED/);
  await assert.rejects(remove(admin, original), /COUPON_CHANGED/);
  await remove(admin, edited);
  assert.equal(await getCoupon(disposable), undefined);
  await assert.rejects(remove(admin, edited), /COUPON_NOT_FOUND/);

  await db.query("UPDATE private.delivery_coupon_uses SET status = 'released', released_at = now() WHERE coupon_id = $1", [coupon]);
  const releasedCoupon = await getCoupon(coupon);
  assert.equal(releasedCoupon.has_usage_history, true);
  for (const row of [releasedCoupon, await getCoupon(business)]) {
    await assert.rejects(update(admin, row, 'LOCKED'), /COUPON_HAS_USAGE_HISTORY/);
    await assert.rejects(remove(admin, row), /COUPON_HAS_USAGE_HISTORY/);
  }
  console.log('Coupon permissions, pricing, quotas, editing, deletion and usage history passed.');
} finally {
  await db.close();
}
