// Run with an installed @electric-sql/pglite/dist/index.js as the argument.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const { PGlite } = await import(pathToFileURL(resolve(process.argv[2])).href);
const db = new PGlite();

try {
  await db.exec(`
    CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role;
    CREATE SCHEMA private; CREATE SCHEMA auth;
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
      SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
    $$;
    CREATE TABLE orders (
      id int PRIMARY KEY, customer_id uuid NOT NULL DEFAULT
        '00000000-0000-0000-0000-000000000001',
      status text NOT NULL, actual_delivered_at timestamptz
    );
    CREATE TABLE reviews (order_id int, direction text);
    CREATE TABLE risk_reports (order_id int, source text, reporter_role_snapshot text);
    CREATE TABLE support_tickets (order_id int, requester_id uuid, status text DEFAULT 'open');
    INSERT INTO orders(id, status, actual_delivered_at) VALUES
      (1, 'delivered', clock_timestamp() - interval '167 hours 59 minutes'),
      (2, 'delivered', clock_timestamp() - interval '168 hours'),
      (3, 'delivered', NULL),
      (4, 'delivering', NULL);
    SELECT set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', false);
  `);
  await db.exec(await readFile(
    'supabase/migrations/20261119065356_customer_order_feedback_window.sql',
    'utf8',
  ));

  const customerWrites = [
    id => `INSERT INTO reviews VALUES (${id}, 'customer_to_driver')`,
    id => `INSERT INTO risk_reports VALUES (${id}, 'manual', 'customer')`,
    id => `INSERT INTO support_tickets(order_id, requester_id) VALUES (${id}, auth.uid())`,
  ];
  for (const write of customerWrites) {
    await db.exec(write(1));
    for (const orderId of [2, 3]) {
      await assert.rejects(db.exec(write(orderId)), {
        code: '23514', message: 'CUSTOMER_ORDER_FEEDBACK_EXPIRED',
      });
    }
  }
  await db.exec(customerWrites[1](4));
  await db.exec(customerWrites[2](4));
  await db.exec(`
    UPDATE orders SET actual_delivered_at = now() - interval '169 hours' WHERE id = 1;
    UPDATE support_tickets SET status = 'in_progress' WHERE order_id = 1;
    INSERT INTO support_tickets(order_id, requester_id) VALUES (NULL, auth.uid());
    INSERT INTO reviews VALUES (2, 'driver_to_customer');
    INSERT INTO risk_reports VALUES (2, 'manual', 'driver'), (2, 'system', 'system');
    SELECT set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000002', false);
    INSERT INTO support_tickets(order_id, requester_id) VALUES
      (2, auth.uid()), (2, '00000000-0000-0000-0000-000000000001');
  `);
  const existing = await db.query('SELECT status FROM support_tickets WHERE order_id = 1');
  assert.deepEqual(existing.rows, [{ status: 'in_progress' }]);
  console.log('Customer feedback SQL checks passed in isolated PostgreSQL.');
} finally {
  await db.close();
}
