// Runs the real wrapper and existing settlement in an isolated PGlite database.
import { readFile } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
import assert from 'node:assert/strict';
const { PGlite } = await import(pathToFileURL(process.argv[2]).href);
const db = new PGlite();
const id = n => `00000000-0000-0000-0000-${String(n).padStart(12,'0')}`;
let checks = 0;
const equal = (a,b) => { assert.deepEqual(a,b); checks++; };
const actor = n => db.query("select set_config('request.jwt.claim.sub',$1,false)",[n ? id(n) : '']);
const photos = (order,count=5) => Array.from({length:count},(_,i) => ({
  storage_path:`r2://media/orders/${id(order)}/delivery-proofs/return/photos/${i}_${id(i)}.jpg`,
  captured_at:'2026-12-05T01:00:00Z',captured_lat:10.77,captured_lng:106.7,
}));
const signature = order => `r2://media/orders/${id(order)}/delivery-proofs/return_signature/photos/1_${id(8)}.png`;
const submit = (order,proofs=photos(order),sig=signature(order)) => db.query(
  'select public.confirm_order_return_with_proofs($1,$2,$3::jsonb,$4)',
  [id(order),'Receiver',JSON.stringify(proofs),sig]);
const fails = async (operation,message) => {
  await assert.rejects(operation, error => error.message.includes(message)); checks++;
};
try {
  await db.exec(`
    create role anon; create role authenticated;
    create schema private; create schema auth;
    grant usage on schema auth,private to authenticated;
    create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    create function private.account_enabled(uuid) returns boolean language sql as $$ select true $$;
    create type order_status as enum ('returning','returned');
    create table orders(id uuid primary key,driver_id uuid,customer_id uuid,status order_status,
      risk_hold_report_id uuid,status_note text,updated_at timestamptz,driver_advance_amount bigint);
    create table order_returns(id uuid primary key,order_id uuid unique,driver_id uuid,risk_report_id uuid,
      status text,fee_status text,receiver_name text,proof_storage_path text,
      arrived_at timestamptz,returned_at timestamptz,updated_at timestamptz,
      destination_lat double precision,destination_lng double precision,driver_return_earning bigint,
      route_distance_m int,fee_payer text);
    create table order_delivery_proofs(id uuid default gen_random_uuid(),order_id uuid,driver_id uuid,
      stage text constraint order_delivery_proofs_stage_check check(stage in ('return')),
      storage_path text,captured_at timestamptz,captured_lat double precision,captured_lng double precision,
      constraint order_delivery_proofs_order_stage_key unique(order_id,stage));
    create table risk_report_interventions(risk_report_id uuid,state text,driver_released_at timestamptz,updated_at timestamptz);
    create table risk_reports(id uuid,status text,resolution text,resolved_at timestamptz,updated_by uuid,updated_at timestamptz);
    create table driver_wallet_transactions(driver_id uuid,order_id uuid,transaction_type text,amount bigint,
      available_delta bigint,idempotency_key text unique,completed_at timestamptz,metadata jsonb,status text default 'completed');
    create table order_status_logs(order_id uuid,status order_status,title text,description text,logged_by uuid);
    create table risk_report_events(risk_report_id uuid,actor_id uuid,event_type text,from_status text,to_status text,details jsonb);
    create function private.enqueue_case_notification(uuid,text,text,text,uuid) returns void language sql as $$ select $$;
  `);
  const legacy = await readFile('supabase/migrations/20260819045858_refund_driver_advance_after_completed_return.sql','utf8');
  // Load the actual command, excluding that historical migration's data repairs.
  await db.exec(legacy.slice(legacy.indexOf('CREATE OR REPLACE FUNCTION'),legacy.indexOf('-- Repair returns')));
  await db.exec(await readFile('supabase/migrations/20261205133532_return_handoff_proof_sets.sql','utf8'));
  for(const order of [100,101]) {
    await db.query("insert into orders values($1,$2,$3,'returning',null,null,now(),100000)",[id(order),id(1),id(2)]);
    await db.query("insert into order_returns(id,order_id,driver_id,risk_report_id,status,destination_lat,destination_lng,driver_return_earning,route_distance_m,fee_payer) values($1,$1,$2,$1,'returning',10.77,106.7,15000,1200,'platform')",[id(order),id(1)]);
    await db.query("insert into risk_report_interventions(risk_report_id,state) values($1,$2)",[id(order),order===100?'return_required':'released']);
    await db.query("insert into risk_reports(id,status) values($1,'action_required')",[id(order)]);
    await db.query("insert into driver_wallet_transactions(driver_id,order_id,transaction_type,amount,available_delta,status) values($1,$2,'cod_advance_capture',100000,-100000,'completed')",[id(1),id(order)]);
  }
  equal((await db.query("select has_function_privilege('anon','public.confirm_order_return_with_proofs(uuid,text,jsonb,text,text)','execute') allowed")).rows[0].allowed,false);
  await actor(null);
  await fails(submit(100),'AUTH_REQUIRED');
  await actor(2);
  await fails(submit(100),'DRIVER_NOT_ASSIGNED');
  await actor(1);
  await fails(submit(100,[]),'INVALID_RETURN_PROOFS');
  await fails(submit(100,photos(100,6)),'INVALID_RETURN_PROOFS');
  await fails(submit(100,photos(100),null),'INVALID_RETURN_PROOFS');
  await fails(submit(100,photos(101)),'INVALID_RETURN_PROOFS');
  await fails(submit(100,[photos(100)[0],photos(100)[0]]),'INVALID_RETURN_PROOFS');
  await fails(submit(100,[{...photos(100)[0],captured_lat:11}]),'RETURN_OUTSIDE_GEOFENCE');
  await fails(submit(101),'RETURN_INTERVENTION_MISMATCH');
  equal((await db.query('select count(*)::int count from order_delivery_proofs')).rows[0].count,0);
  await db.exec('set role authenticated');
  await submit(100); await submit(100);
  await db.exec('reset role');
  equal((await db.query("select count(*)::int count from order_delivery_proofs where order_id=$1",[id(100)])).rows[0].count,6);
  equal((await db.query("select count(*)::int count from order_status_logs where order_id=$1",[id(100)])).rows[0].count,1);
  equal((await db.query("select count(*)::int count from driver_wallet_transactions where transaction_type='return_earning'")).rows[0].count,1);
  equal((await db.query("select sum(available_delta)::int amount from driver_wallet_transactions where order_id=$1 and transaction_type in ('return_earning','cod_release')",[id(100)])).rows[0].amount,115000);
  await fails(submit(100,photos(100,1)),'INVALID_RETURN_COMPLETE_STATE');
  console.log(`Return handoff proofs: ${checks} checks passed (isolated database).`);
} finally { await db.close(); }
