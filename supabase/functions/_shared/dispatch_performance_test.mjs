import test from 'node:test';
import assert from 'node:assert/strict';
import { dispatchBatch } from './dispatch_batch.mjs';

// These deterministic budgets detect extra network calls. Device latency and
// public OSRM availability are measured separately during operational QA.
for (const orderCount of [1, 5, 20]) {
  test(`dispatch network budget with ${orderCount} orders and 20 shared drivers`, async () => {
    const candidates = Array.from({length: 20}, (_, index) => ({
      user_id: String(index), current_lat: 11 + index / 100000,
      current_lng: 106.6, dispatch_mode: 'nearby', rating: 4.5,
    }));
    const jobs = Array.from({length: orderCount}, (_, index) => ({
      id: String(index).padStart(2, '0'), created_at: new Date(1795132800000 + index).toISOString(),
      pickup_lat: 11, pickup_lng: 106.61, delivery_lat: 11.01, delivery_lng: 106.62,
      business_policy: {values: {dispatch_candidate_limit: 20}}, candidates,
    }));
    let now = 1795132801000, routingCalls = 0, commitCalls = 0;
    const selected = new Set();
    const result = await dispatchBatch(jobs, {
      now: () => now,
      assertOwner: async () => {},
      routeOptions: {fetcher: async url => {
        routingCalls++;
        now += 500;
        const query = new URL(url).searchParams;
        const origins = query.get('sources').split(';');
        const targets = query.get('destinations').split(';');
        assert.equal(origins.length, 20);
        const distances = origins.map((_, row) => targets.map(() => 300 + row * 10));
        return Response.json({code: 'Ok', distances,
          durations: distances.map(row => row.map(value => value / 5))});
      }},
      commitOffer: async (_, ranked) => {
        commitCalls++;
        now += 50;
        const closest = ranked.find(driver => !selected.has(driver.user_id));
        assert.ok(closest);
        selected.add(closest.user_id);
        return closest.user_id;
      },
    });
    assert.equal(result.offered, orderCount);
    assert.equal(commitCalls, orderCount);
    assert.equal(routingCalls, Math.ceil(orderCount / 10));
    assert.equal(result.failed, 0);
    assert.equal(result.deferred, 0);
    assert.ok(result.elapsed_ms < 10000);
  });
}
