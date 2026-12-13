import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { calculateEta } from '../../supabase/functions/_shared/delivery_eta.mjs';
import { etaPredictors } from '../../supabase/functions/_shared/delivery_eta_predictors.mjs';
import { buildTrafficProfile } from '../../supabase/functions/_shared/delivery_eta_synthetic.mjs';
import { WarehousePickupModel, toPickupMinutes } from '../../supabase/functions/_shared/delivery_eta_pickup_model.mjs';
import { TravelDurationModel } from '../../supabase/functions/_shared/delivery_eta_travel_model.mjs';

const readJson = path => JSON.parse(readFileSync(new URL(path, import.meta.url), 'utf8'));
const metadata = readJson('../../output/eta_pickup/model.json');
const parity = readJson('../../output/eta_pickup/parity_vectors.json');
const model = new WarehousePickupModel(metadata);
const warehouses = Object.fromEntries(metadata.warehouses.map(site => [site.key, site]));
const coords = site => ({ pickup_lat: site.lat, pickup_lng: site.lng });

const fixture = readJson('../../packages/giaohang_mobile/test/fixtures/utraffic_routes.json');
const route = item => ({
  distance_meters: item.distance,
  osrm_seconds: item.duration,
  points: item.geometry.coordinates,
  annotation_nodes: item.legs[0].annotation.nodes,
});
const approach = route(fixture.driver_to_pickup);
const delivery = route(fixture.cmt8_pham_van_dong);
const offMapRoute = {
  distance_meters: 1500,
  osrm_seconds: 240,
  points: [[106.67, 10.8], [106.67, 11.0], [106.68, 10.82]],
};
const assignedAt = '2026-12-04T05:00:00.000Z';
const now = Date.parse(assignedAt);
const getPickupPrediction = (order, at) => model.predict(order, at);

test('both assignment handlers can use the packaged models only on opted-in demo orders', async () => {
  const regressionCalls = [];
  const client = {
    rpc: (name, args) => {
      regressionCalls.push([name, args]);
      return { abortSignal: async () => ({ data: [{ pickup_minutes: 4 }], error: null }) };
    },
  };
  const warehouse = { ...coords(warehouses.warehouse_1), traffic_demo_key: 'off_peak' };
  const demo = etaPredictors(client, warehouse, 'true');
  assert.equal(demo.getPickupPrediction(warehouse, assignedAt).pickup_minutes, 3);
  assert.ok(demo.getTravelPrediction(approach, assignedAt).travel_minutes > 0);
  assert.equal(regressionCalls.length, 0);
  for (const [order, flag] of [[warehouse, undefined], [{ ...warehouse, traffic_demo_key: null }, 'true']]) {
    const ordinary = etaPredictors(client, order, flag);
    assert.equal(ordinary.getTravelPrediction, undefined);
    assert.equal((await ordinary.getPickupPrediction(order, assignedAt)).pickup_minutes, 4);
  }
  assert.equal(regressionCalls.length, 2);
});

async function estimate(site, options = {}) {
  const assignment = options.assignedAt ?? assignedAt;
  const order = {
    ...coords(site),
    status: 'assigned',
    driver_id: options.driverId ?? 'fixture-driver',
    delivery_lng: delivery.points.at(-1)[0],
    delivery_lat: delivery.points.at(-1)[1],
    delivery_eta: options.previous,
  };
  const driver = {
    current_lng: approach.points[0][0],
    current_lat: approach.points[0][1],
    location_updated_at: assignment,
  };
  let routesUsed = 0;
  const snapshot = await calculateEta({
    order,
    driver,
    assignedAt: assignment,
    now: Date.parse(assignment),
    getRoute: async () => ++routesUsed === 1 ? approach : options.delivery ?? delivery,
    getPickupPrediction: options.getPickupPrediction ?? getPickupPrediction,
    getTravelPrediction: options.getTravelPrediction,
  });
  assert.equal(routesUsed, snapshot === options.previous ? 0 : 2);
  return snapshot;
}

test('LightGBM export matches Python feature encoding and predictions, including local midnight', () => {
  assert.equal(parity.length, 50);
  for (const vector of parity) {
    const order = coords(warehouses[vector.warehouse]);
    const input = model.prepare(order, vector.expected_arrival);
    assert.deepEqual(input.features, vector.features);
    assert.ok(Math.abs(model.model.predict(input.features) - vector.raw_minutes) < 1e-12);
    assert.equal(model.predict(order, vector.expected_arrival).pickup_minutes, vector.pickup_minutes);
  }
});

test('pickup model uses covered points and a valid zoned arrival time', () => {
  const site = warehouses.warehouse_1;
  assert.equal(model.predict(coords({ ...site, lat: site.lat + 0.000002 }), assignedAt), null);
  assert.equal(model.predict({ ...coords(site), pickup_lat: undefined }, assignedAt), null);
  assert.equal(model.predict(coords(site), '2026-12-04T12:00:00'), null);
  assert.equal(model.predict(coords(site), 'invalidZ'), null);
  assert.equal(toPickupMinutes(0.4), 1);
  assert.equal(toPickupMinutes(2.5), 3);
  assert.equal(toPickupMinutes(60), 60);
  for (const value of [null, NaN, Infinity, -1, 0, 60.1]) {
    assert.equal(toPickupMinutes(value), null);
  }
});

test('sample routes use the existing travel model and the new pickup model to produce initial ETA', async () => {
  const expectedArrivals = [];
  const snapshots = await Promise.all(Object.values(warehouses).map(site => estimate(site, {
    getPickupPrediction: (order, at) => {
      expectedArrivals.push(Date.parse(at));
      return getPickupPrediction(order, at);
    },
  })));
  for (const snapshot of snapshots) {
    assert.equal(snapshot.approach.used_ai, true);
    assert.equal(snapshot.delivery.used_ai, true);
    assert.equal(snapshot.approach.forecast_at, snapshot.delivery.forecast_at);
    assert.equal(snapshot.pickup_duration_source, 'warehouse_pickup_lightgbm_v1');
    assert.equal(snapshot.pickup_model_version, metadata.version);
    assert.equal(snapshot.pickup_sample_source, 'synthetic');
    assert.equal(snapshot.pickup_sample_count, 14);
    assert.equal(snapshot.preparation_minutes, 0);
    assert.equal(snapshot.handoff_minutes, 5);
    const expectedTotal = snapshot.approach.travel_minutes + snapshot.pickup_minutes
      + snapshot.delivery.travel_minutes + snapshot.handoff_minutes;
    assert.ok(Math.abs(snapshot.initial_total_minutes - expectedTotal) < 1e-10);
    assert.ok(Math.abs(Date.parse(snapshot.initial_predicted_at) - now - expectedTotal * 60000) < 1);
  }
  const [first, second] = snapshots;
  assert.deepEqual(snapshots.map(eta => eta.pickup_minutes), [3, 10]);
  assert.ok(Math.abs(second.initial_total_minutes - first.initial_total_minutes - 7) < 1e-10);
  assert.equal(expectedArrivals.length, snapshots.length);
  for (const expectedArrival of expectedArrivals) {
    assert.ok(Math.abs(expectedArrival - now - first.approach.travel_minutes * 60000) < 1);
  }
});

test('an unsupported delivery route and pickup point use their own fallbacks', async () => {
  const snapshot = await estimate({ lat: 10.8, lng: 106.67 }, { delivery: offMapRoute });
  assert.equal(snapshot.approach.used_ai, true);
  assert.equal(snapshot.delivery.used_ai, false);
  assert.equal(snapshot.delivery.travel_minutes, 4);
  assert.equal(snapshot.pickup_minutes, 5);
  assert.equal(snapshot.pickup_model_version, undefined);
});

test('pickup inference errors still return five minutes and preserve both travel predictions', async () => {
  const site = warehouses.warehouse_1;
  const original = await estimate(site);
  const fallback = await estimate(site, {
    getPickupPrediction: () => { throw new Error('fixture inference failure'); },
  });
  assert.equal(fallback.pickup_minutes, 5);
  assert.deepEqual(fallback.approach, original.approach);
  assert.deepEqual(fallback.delivery, original.delivery);
});

test('a fixed ETA stays fixed and reassignment runs the new pickup prediction', async () => {
  const previous = await estimate(warehouses.warehouse_1);
  const cached = await estimate(warehouses.warehouse_1, {
    previous,
    getPickupPrediction: () => { assert.fail('unexpected reforecast'); },
  });
  const reassignedAt = new Date(now + 60_000).toISOString();
  const reassigned = await estimate(warehouses.warehouse_2, {
    previous, assignedAt: reassignedAt, driverId: 'new-fixture-driver',
  });
  assert.strictEqual(cached, previous);
  assert.equal(reassigned.assigned_at, reassignedAt);
  assert.equal(reassigned.driver_id, 'new-fixture-driver');
  assert.equal(reassigned.pickup_minutes, 10);
});

test('direct travel export matches Python and compares to segment LightGBM on the same held-out routes', () => {
  const travel = new TravelDurationModel(readJson('../../output/eta_pickup/travel_model.json'));
  const vectors = readJson('../../output/eta_pickup/travel_parity_vectors.json');
  let segmentError = 0;
  for (const vector of vectors) {
    const routeFixture = readJson(`../../output/eta_simulation/osrm_routes/${vector.route_id}.json`);
    const input = route(routeFixture.routes[0]);
    const prepared = travel.features(input, vector.at);
    assert.deepEqual(prepared, vector.features);
    assert.ok(Math.abs(travel.model.predict(prepared) - vector.raw_minutes) < 1e-12);
    const predicted = travel.predict(input, vector.at);
    if (vector.covered) {
      assert.ok(Math.abs(predicted.travel_minutes - vector.raw_minutes) < 1e-12);
    } else {
      assert.equal(predicted, null);
    }
    const segment = buildTrafficProfile(input, vector.at);
    assert.ok(segment.used_ai);
    segmentError += Math.abs(segment.travel_minutes - vector.actual_minutes);
  }
  console.log(`Segment LightGBM MAE on ${vectors.length} synthetic cases: ${(segmentError / vectors.length).toFixed(3)} min`);
});

test('direct ETA uses both OSRM baselines and passes predicted pickup completion to the delivery model', async () => {
  const travel = new TravelDurationModel(readJson('../../output/eta_pickup/travel_model.json'));
  const calls = [];
  const estimateWithTravel = site => estimate(site, {
    getTravelPrediction: (road, at) => {
      calls.push([road.osrm_seconds, Date.parse(at)]);
      return travel.predict(road, at);
    },
  });
  const first = await estimateWithTravel(warehouses.warehouse_1);
  const second = await estimateWithTravel(warehouses.warehouse_2);
  assert.equal(first.approach.travel_minutes, second.approach.travel_minutes);
  assert.deepEqual([first.pickup_minutes, second.pickup_minutes], [3, 10]);
  for (const [index, snapshot] of [first, second].entries()) {
    assert.equal(snapshot.model_version, travel.metadata.version);
    assert.equal(snapshot.pickup_model_version, metadata.version);
    assert.equal(snapshot.handoff_minutes, 5);
    assert.equal(snapshot.approach.travel_duration_source, 'route_duration_lightgbm_v1');
    assert.equal(snapshot.delivery.travel_duration_source, 'route_duration_lightgbm_v1');
    assert.equal(snapshot.approach.baseline_minutes, approach.osrm_seconds / 60);
    assert.equal(snapshot.delivery.baseline_minutes, delivery.osrm_seconds / 60);
    assert.deepEqual(calls[2 * index], [approach.osrm_seconds, now]);
    assert.equal(calls[2 * index + 1][0], delivery.osrm_seconds);
    const expectedDeparture = now + (snapshot.approach.travel_minutes + snapshot.pickup_minutes) * 60000;
    assert.ok(Math.abs(calls[2 * index + 1][1] - expectedDeparture) < 1);
    const durations = snapshot.approach.travel_minutes + snapshot.pickup_minutes + snapshot.delivery.travel_minutes;
    assert.ok(Math.abs(snapshot.initial_total_minutes - durations - 5) < 1e-10);
  }
});

test('direct ETA uses the OSRM result when the duration model cannot predict a leg', async () => {
  const travel = new TravelDurationModel(readJson('../../output/eta_pickup/travel_model.json'));
  const snapshot = await estimate({ lat: 10.8, lng: 106.67 }, {
    delivery: offMapRoute,
    getTravelPrediction: (road, at) => {
      if (road === approach) throw new Error('fixture inference failure');
      return travel.predict(road, at);
    },
  });
  assert.equal(snapshot.approach.travel_duration_source, 'osrm');
  assert.equal(snapshot.approach.travel_minutes, approach.osrm_seconds / 60);
  assert.equal(snapshot.delivery.travel_duration_source, 'osrm');
  assert.equal(snapshot.delivery.travel_minutes, 4);
  assert.equal(snapshot.pickup_minutes, 5);
});
