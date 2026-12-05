// Read-only network checks. Uses only the app's existing public anon key.
// This checks endpoint/schema readiness; it does not simulate an authenticated handoff.
import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';

const config = await readFile('packages/giaohang_config/lib/src/supabase_constants.dart','utf8');
const supabaseUrl = config.match(/https:\/\/[a-z0-9]+\.supabase\.co/)?.[0];
const anonKey = config.match(/eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+/)?.[0];
if (!supabaseUrl || !anonKey) throw new Error('Could not resolve existing runtime Supabase config');
const gateway = 'https://giaohang-r2-gateway.sidat-giaohang.workers.dev';
const headers = { apikey:anonKey, authorization:`Bearer ${anonKey}`, 'content-type':'application/json' };
const orderSource = await readFile('apps/operations_web/lib/features/support_orders/data/support_order_selection.dart','utf8');
const orderSelection = orderSource.match(/'''([\s\S]*?)'''/)?.[1];
const ticketSource = await readFile('apps/operations_web/lib/features/support/data/support_ticket_repository.dart','utf8');
const ticketDefinition = ticketSource.match(/static const selection\s*=([\s\S]*?);/)?.[1];
const ticketSelection = [...ticketDefinition.matchAll(/'([^']*)'/g)].map(match=>match[1]).join('');
const selection = `*,driver:users!order_returns_driver_id_fkey(full_name),order:orders!order_returns_order_id_fkey!inner(${orderSelection},tickets:support_tickets!support_tickets_order_id_fkey(${ticketSelection}))`;

const health = await fetch(`${gateway}/health`,{signal:AbortSignal.timeout(15000)});
assert.equal(health.status,200);
assert.equal((await health.json()).ok,true);
console.log('R2 Gateway health: OK');
const upload = await fetch(`${gateway}/v1/media/upload-ticket`,{
  method:'POST',headers:{'content-type':'application/json'},signal:AbortSignal.timeout(15000),
  body:JSON.stringify({purpose:'delivery_proof',stage:'return_signature',separateReturnSignature:true}),
});
assert.equal(upload.status,401);
console.log('R2 upload rejects an unsigned request: OK');

const rpc = await fetch(`${supabaseUrl}/rest/v1/rpc/confirm_order_return_with_proofs`,{
  method:'POST',headers,signal:AbortSignal.timeout(15000),
  body:JSON.stringify({p_order_id:'00000000-0000-0000-0000-000000000000',p_receiver_name:'Readiness test',p_photos:[],p_signature_path:null}),
});
const rpcBody = await rpc.json();
assert.equal(rpcBody.code,'42501',`RPC readiness failed (${rpc.status} ${rpcBody.code}): ${rpcBody.message}`);
console.log('New return RPC is exposed and denies anonymous execution: OK');

const query = new URL(`${supabaseUrl}/rest/v1/order_returns`);
// Match postgrest-dart select(): strip unquoted formatting whitespace.
query.searchParams.set('select',selection.replace(/\s+/g,''));
query.searchParams.set('limit','0');
const projection = await fetch(query,{headers,signal:AbortSignal.timeout(15000)});
const projectionBody = await projection.json();
assert.ok(projection.status===200 || projectionBody.code==='42501',`Return projection is invalid (${projection.status} ${projectionBody.code}): ${projectionBody.message}; ${projectionBody.details}`);
console.log('Return queue nested relationships resolve in the deployed Data API: OK');
