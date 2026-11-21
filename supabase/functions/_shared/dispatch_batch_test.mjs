import test from 'node:test';
import assert from 'node:assert/strict';
import { dispatchBatch } from './dispatch_batch.mjs';
import { quoteDispatchPickupGroup } from './road_distance.mjs';
import { withDispatchOrderLeases } from './dispatch_order_leases.mjs';

const driver = (id, extra = {}) => ({user_id: id, current_lat: 11 + Number(id) / 100000,
  current_lng: 106.6, dispatch_mode: 'nearby', rating: 4.5, ...extra});
const job = (id, candidates) => ({id, created_at: `2026-11-20T00:00:${id.padStart(2, '0')}Z`,
  pickup_lat: 11, pickup_lng: 106.61, delivery_lat: 11.01, delivery_lng: 106.62, candidates});

function router(distance = (row, column) => 100 + row * 10 + column) {
  const requests = [];
  return {requests, fetcher: async url => {
    const parsed = new URL(url);
    const sources = parsed.searchParams.get('sources').split(';').map(Number);
    const destinations = parsed.searchParams.get('destinations').split(';').map(Number);
    const coordinates = parsed.pathname.split('/').at(-1).split(';');
    assert.ok(coordinates.length <= 50);
    requests.push({sources, destinations, coordinates});
    const distances = sources.map((_, row) => destinations.map((_, column) => distance(row, column)));
    return Response.json({code: 'Ok', distances,
      durations: distances.map(row => row.map(value => value == null ? null : value / 5))});
  }};
}

test('20 drivers and 5 orders share one 20 by 5 matrix and keep oldest-first nearest-free offers', async () => {
  const candidates = Array.from({length: 20}, (_, i) => driver(String(i)));
  const jobs = Array.from({length: 5}, (_, i) => job(String(i), candidates));
  const routing = router();
  const taken = new Set();
  const offers = [];
  const result = await dispatchBatch([...jobs].reverse(), {
    routeOptions: routing, assertOwner: async () => {},
    commitOffer: async (id, ranked) => {
      const free = ranked.find(candidate => !taken.has(candidate.user_id));
      if (!free) return null;
      taken.add(free.user_id);
      offers.push([id, free.user_id]);
      return free.user_id;
    },
  });
  assert.deepEqual(offers, [['0', '0'], ['1', '1'], ['2', '2'], ['3', '3'], ['4', '4']]);
  assert.equal(result.offered, 5);
  assert.equal(routing.requests.length, 1);
  assert.equal(routing.requests[0].sources.length, 20);
  assert.equal(routing.requests[0].destinations.length, 5);
});

test('overlapping candidates remain eligible only for their own orders', async () => {
  const jobs = [job('0', [driver('0'), driver('1')]), job('1', [driver('1'), driver('2')])];
  const quotes = await quoteDispatchPickupGroup(jobs, router());
  assert.deepEqual(quotes.map(list => list.map(c => c.user_id)), [['0', '1'], ['1', '2']]);
});

test('road distance wins and equal distances retain rating then duration ordering', async () => {
  const candidates = [driver('0', {rating: 5}), driver('1', {rating: 4}), driver('2', {rating: 4.9})];
  const [ranked] = await quoteDispatchPickupGroup([job('0', candidates)], router(row => [1800, 480, 480][row]));
  assert.deepEqual(ranked.map(c => c.user_id), ['2', '1', '0']);
});

test('all candidates beyond the first matrix chunk are considered', async () => {
  const candidates = Array.from({length: 110}, (_, i) => driver(String(i)));
  const routing = router(row => 500 - row);
  const [ranked] = await quoteDispatchPickupGroup([job('0', candidates)], routing);
  assert.equal(routing.requests.length, 3);
  assert.equal(ranked.length, 110);
  assert.ok(ranked.some(c => c.user_id === '109'));
});

test('a failed matrix chunk never commits a partial nearest-driver result', async () => {
  const candidates = Array.from({length: 60}, (_, i) => driver(String(i)));
  let calls = 0;
  const routing = router();
  const result = await dispatchBatch([job('0', candidates)], {
    routeOptions: {fetcher: url => ++calls === 2 ? Promise.reject(new Error('offline')) : routing.fetcher(url)},
    assertOwner: async () => {}, commitOffer: () => assert.fail('Incomplete route results committed'),
  });
  assert.equal(result.failed, 1);
  assert.equal(result.offered, 0);
});

test('a routing failure in one area does not stop another area', async () => {
  let calls = 0;
  const routing = router();
  const committed = [];
  const result = await dispatchBatch([job('0', [driver('0')]), job('1', [driver('1')])], {
    routeOptions: {fetcher: url => ++calls === 1 ? Promise.reject(new Error('offline')) : routing.fetcher(url)},
    assertOwner: async () => {}, commitOffer: async id => { committed.push(id); return '1'; },
  });
  assert.deepEqual(committed, ['1']);
  assert.equal(result.failed, 1);
});

test('one commit failure does not stop another order using the same matrix', async () => {
  const result = await dispatchBatch([job('0', [driver('0')]), job('1', [driver('0')])], {
    routeOptions: router(), assertOwner: async () => {},
    commitOffer: async id => { if (id === '0') throw new Error('DB unavailable'); return '0'; },
  });
  assert.equal(result.failed, 1);
  assert.equal(result.offered, 1);
});

test('no-candidate and no-route outcomes are distinct and preserve the 2 km policy', async () => {
  const events = [];
  const result = await dispatchBatch([job('0', []), job('1', [driver('0')])], {
    routeOptions: router(() => 2000.1), assertOwner: async () => {},
    commitOffer: () => assert.fail('Over-radius offer'), onOrder: event => events.push(event.outcome),
  });
  assert.deepEqual(events, ['no_candidates', 'no_road_match']);
  assert.equal(result.waiting, 2);
});

test('a lost lease prevents the associated commit', async () => {
  const result = await dispatchBatch([job('0', [driver('0')])], {
    routeOptions: router(), assertOwner: async () => { throw new Error('ROAD_DISPATCH_LEASE_LOST'); },
    commitOffer: () => assert.fail('Lease owner changed'),
  });
  assert.equal(result.failed, 1);
});

test('shared matrix retains per-order radius snapshots, null routes and snap validation', async () => {
  const jobs = [job('0', [driver('0')]), job('1', [driver('0')])];
  jobs[1].business_policy = {values: {auto_radius_m: 2500}};
  const offered = [];
  const result = await dispatchBatch(jobs, {
    routeOptions: router(() => 2200), assertOwner: async () => {},
    commitOffer: async id => { offered.push(id); return '0'; },
  });
  assert.deepEqual(offered, ['1']);
  assert.equal(result.waiting, 1);
  const [unreachable] = await quoteDispatchPickupGroup([jobs[0]], router(() => null));
  assert.deepEqual(unreachable, []);
  const [snappedTooFar] = await quoteDispatchPickupGroup([jobs[0]], {
    fetcher: async () => Response.json({code: 'Ok', distances: [[100]], durations: [[10]],
      sources: [{distance: 101}], destinations: [{distance: 0}]}),
  });
  assert.deepEqual(snappedTooFar, []);
});

test('shared pickup quotes still enforce nearby delivery limits and destination rules', async () => {
  const nearby = driver('0', {nearby_delivery_limit_m: 5000});
  const destination = driver('1', {dispatch_mode: 'destination', destination_lat: 11.08,
    destination_lng: 106.6, destination_expires_at: '2026-11-20T08:00:00Z'});
  const matrices = [ [[400], [2800]], [[4999]], [[3000,8000], [0,5000], [2800,10000]] ];
  let calls = 0;
  let selected;
  await dispatchBatch([job('0', [nearby, destination])], {
    routeOptions: {fetcher: async () => {
      const distances = matrices[calls++];
      return Response.json({code: 'Ok', distances, durations: distances.map(row => row.map(d => d / 5))});
    }},
    assertOwner: async () => {}, commitOffer: async (_, ranked) => {selected = ranked; return ranked[0].user_id;},
  });
  assert.deepEqual(selected.map(c => c.user_id), ['1', '0']);
  assert.equal(selected[1].delivery_route.distance_meters, 4999);
  assert.equal(selected[0].destination_route.remaining_meters, 5000);
});

test('expired run budget leaves orders for retry', async () => {
  let clock = 0;
  const routing = router();
  const result = await dispatchBatch([job('0', [driver('0')])], {
    now: () => clock,
    routeOptions: {fetcher: async url => { clock = 19000; return routing.fetcher(url); }},
    assertOwner: async () => {}, commitOffer: () => assert.fail('Budget expired'),
  });
  assert.equal(result.deferred, 1);
});

function leaseRedis() {
  const values = new Map();
  return async ([command, script, count, ...args]) => {
    if (command === 'GET') return values.get(script) ?? null;
    if (command === 'SET') { values.set(script, count); return 'OK'; }
    const keys = args.slice(0, count), token = args[count];
    if (script.includes('local claimed')) {
      return keys.flatMap((key, index) => {
        if (values.has(key)) return [];
        values.set(key, token);
        return [index + 1];
      });
    }
    for (const key of keys) if (values.get(key) === token) values.delete(key);
    return 1;
  };
}

test('overlapping workers claim each order once while a different order can proceed', async () => {
  const redis = leaseRedis();
  await withDispatchOrderLeases(redis, [job('0', [])], async (first, check) => {
    assert.equal(first.length, 1);
    await withDispatchOrderLeases(redis, [job('0', []), job('1', [])], async second => {
      assert.deepEqual(second.map(order => order.id), ['1']);
    });
    await check('0');
  });
  await withDispatchOrderLeases(redis, [job('0', [])], async owned => assert.equal(owned.length, 1));
});

test('an expired worker cannot release a successor order lease', async () => {
  const redis = leaseRedis();
  await withDispatchOrderLeases(redis, [job('0', [])], async (_, check) => {
    await redis(['SET', 'road:dispatch:order:0', 'successor']);
    await assert.rejects(check('0'), /ROAD_DISPATCH_LEASE_LOST/);
  });
  assert.equal(await redis(['GET', 'road:dispatch:order:0']), 'successor');
});
