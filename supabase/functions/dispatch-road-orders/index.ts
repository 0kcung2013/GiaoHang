import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';
import { dispatchBatch } from '../_shared/dispatch_batch.mjs';
import { withDispatchOrderLeases } from '../_shared/dispatch_order_leases.mjs';
import { createRoadRedis, roadRouteOptions } from '../_shared/road_redis.mjs';

const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { 'Content-Type': 'application/json' },
});

Deno.serve(async req => {
  if (req.method !== 'POST') return json({ error: 'METHOD_NOT_ALLOWED' }, 405);
  const secret = req.headers.get('x-road-dispatch-secret');
  if (!secret) return json({ error: 'AUTH_REQUIRED' }, 401);
  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } });
  let orderId: string | null = null;
  try {
    const body = await req.json();
    if (body.order_id != null) {
      if (typeof body.order_id !== 'string' ||
          !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(body.order_id)) {
        return json({error: 'INVALID_ORDER_ID'}, 400);
      }
      orderId = body.order_id;
    }
  } catch { return json({error: 'INVALID_BODY'}, 400); }
  // Vault authentication and all candidate snapshots use one database request.
  const { data: work, error: workError } = await admin.rpc('road_dispatch_batch',
    { p_secret: secret, p_order_id: orderId });
  if (workError) {
    const denied = workError.message.includes('AUTH_REQUIRED');
    console.error(JSON.stringify({event: 'road_dispatch_lookup_failed', code: workError.code}));
    return json({error: denied ? 'AUTH_REQUIRED' : 'DISPATCH_LOOKUP_FAILED'}, denied ? 401 : 503);
  }
  try {
    const redis = createRoadRedis(name => Deno.env.get(name));
    const result = await withDispatchOrderLeases(redis, work ?? [], async (owned, assertOwner) => ({
      ...await dispatchBatch(owned, {
        assertOwner,
        routeOptions: roadRouteOptions(redis, Deno.env.get('OSRM_BASE_URL')),
        commitOffer: async (id, candidates) => {
          const {data, error} = await admin.rpc('commit_road_driver_offer',
            {p_order_id: id, p_candidates: candidates});
          if (error) throw new Error('DISPATCH_COMMIT_FAILED:' + error.code);
          return data;
        },
        onOrder: event => console.log(JSON.stringify({event: 'road_dispatch_order', ...event})),
      }),
      busy_orders: (work?.length ?? 0) - owned.length,
    }));
    console.log(JSON.stringify({ event: 'road_dispatch', ...result }));
    return json(result);
  } catch (error) {
    // Cron retries pending orders. Never select using a direct-distance fallback.
    console.error(JSON.stringify({ event: 'road_dispatch_unavailable',
      reason: error instanceof Error ? error.message : 'DISPATCH_UNAVAILABLE' }));
    return json({ error: 'ROAD_DISPATCH_UNAVAILABLE' }, 503);
  }
});
