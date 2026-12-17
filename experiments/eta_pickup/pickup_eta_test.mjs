import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { calculateEta } from '../../supabase/functions/_shared/delivery_eta.mjs';
import { etaPredictors } from '../../supabase/functions/_shared/delivery_eta_predictors.mjs';
import { buildTrafficProfile } from '../../supabase/functions/_shared/delivery_eta_synthetic.mjs';
import {
  WarehousePickupModel,
  pickupLocationKey,
  toPickupMinutes,
} from '../../supabase/functions/_shared/delivery_eta_pickup_model.mjs';
import {
  clearPickupModelCache,
  predictUnifiedPickupDuration,
} from '../../supabase/functions/_shared/delivery_eta_pickup_registry.mjs';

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

async function estimate(site, options = {}) {
  const assignment = options.assignedAt ?? assignedAt;
  const order = {
    ...coords(site),
    business_owner_id: options.businessOwnerId ?? null,
    status: 'assigned',
    driver_id: options.driverId ?? 'fixture-driver',
    delivery_lng: delivery.points.at(-1)[0],
    delivery_lat: delivery.points.at(-1)[1],
    traffic_demo_key: options.scenario,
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
  });
  assert.equal(routesUsed, snapshot === options.previous ? 0 : 2);
  return snapshot;
}

test('etaPredictors uses unified LightGBM for BOTH ordinary and demo orders and NEVER calls SQL linear regression', async () => {
  clearPickupModelCache();
  const rpcCalls = [];
  const client = {
    rpc: (name) => {
      rpcCalls.push(name);
      if (name === 'get_active_pickup_duration_model') {
        return {
          abortSignal: async () => ({
            data: [{ version: metadata.version, artifact: metadata }],
            error: null,
          }),
        };
      }
      throw new Error(`Unexpected RPC called: ${name}`);
    },
  };

  // 1. Demo order
  const demoOrder = { ...coords(warehouses.warehouse_1), traffic_demo_key: 'off_peak' };
  const demo = etaPredictors(client);
  const demoRes = await demo.getPickupPrediction(demoOrder, assignedAt);
  assert.equal(demoRes.used_lightgbm, true);
  assert.equal(demoRes.pickup_minutes, 3);
  assert.equal(demo.getTravelPrediction, undefined);

  // 2. Ordinary order STILL uses LightGBM for pickup and keeps existing travel model untouched!
  const ordinaryWarehouse = { ...coords(warehouses.warehouse_2), traffic_demo_key: null };
  const ordinary = etaPredictors(client);
  assert.equal(ordinary.getTravelPrediction, undefined);
  const ordRes = await ordinary.getPickupPrediction(ordinaryWarehouse, assignedAt);
  assert.equal(ordRes.used_lightgbm, true);
  assert.equal(ordRes.pickup_minutes, 10);

  // 3. Brand new ordinary location falls back to 5m (never linear regression / global average)
  const newShop = { pickup_lat: 10.7712, pickup_lng: 106.6981, traffic_demo_key: null };
  const newRes = await ordinary.getPickupPrediction(newShop, assignedAt);
  assert.equal(newRes.used_lightgbm, false);
  assert.equal(newRes.pickup_minutes, 5);
  assert.equal(newRes.fallback_reason, 'location_new');

  // Verify SQL linear regression RPC was NEVER invoked and DB model was cached!
  assert.equal(rpcCalls.includes('predict_warehouse_pickup_minutes'), false);
  assert.deepEqual(rpcCalls, ['get_active_pickup_duration_model']);
});

test('LightGBM export matches Python feature encoding and predictions bit-for-bit, including UTC+7 midnight', () => {
  assert.ok(parity.length >= 10);
  for (const vector of parity) {
    const prof = metadata.locations[vector.location_key];
    const order = coords(prof);
    const input = model.prepare(order, vector.expected_arrival);
    assert.equal(input.supported, true);
    assert.equal(input.locationKey, vector.location_key);
    assert.equal(input.features.length, vector.features.length);
    for (let i = 0; i < vector.features.length; i++) {
      assert.ok(
        Math.abs(input.features[i] - vector.features[i]) < 1e-12,
        `Feature ${i} mismatch: js=${input.features[i]} py=${vector.features[i]}`,
      );
    }
    const raw = model.model.predict(input.features);
    assert.ok(Math.abs(raw - vector.raw_minutes) < 1e-12, `Raw mismatch: ${raw} vs ${vector.raw_minutes}`);
    const pred = model.predict(order, vector.expected_arrival);
    assert.equal(pred.used_lightgbm, true);
    assert.equal(pred.pickup_minutes, vector.pickup_minutes);
  }
});

test('location identity uses stable business key, tight 4dp grid, and exact demo warehouses without 40m merging', () => {
  const ownerA = '11111111-1111-1111-1111-111111111111';
  const ownerB = '22222222-2222-2222-2222-222222222222';
  // Two neighboring businesses at the exact same coordinates stay distinct!
  assert.notEqual(
    pickupLocationKey({ pickup_lat: 10.7849, pickup_lng: 106.6684, business_owner_id: ownerA }),
    pickupLocationKey({ pickup_lat: 10.7849, pickup_lng: 106.6684, business_owner_id: ownerB }),
  );
  // Two non-business points ~30m apart do NOT merge into one key.
  assert.notEqual(
    pickupLocationKey({ pickup_lat: 10.7849, pickup_lng: 106.6684 }),
    pickupLocationKey({ pickup_lat: 10.7852, pickup_lng: 106.6684 }),
  );
  // Half-away-from-zero rounding matches PostgreSQL round(numeric, 4) and Python Decimal.
  assert.equal(
    pickupLocationKey({ pickup_lat: 10.78495, pickup_lng: 106.66845 }),
    'loc:10.7850,106.6685',
  );
});

test('new location, low-data location, untrained location, invalid inputs, and invalid raw predictions all fall back to 5m', () => {
  const ownerId = '11111111-1111-1111-1111-111111111111';
  const trainedBizKey = `biz:${ownerId}@10.7800,106.6800`;
  const lowDataKey = 'loc:10.7900,106.6900';
  const untrainedKey = 'loc:10.8000,106.7000';

  const customArtifact = {
    ...metadata,
    version: 'pickup_lgbm_custom_v2',
    locations: {
      ...metadata.locations,
      [trainedBizKey]: {
        key: trainedBizKey,
        sample_source: 'observed',
        sample_count: 25,
        distinct_days: 6,
        mean_minutes: 10.0,
        median_minutes: 10.0,
        std_minutes: 0.408248290463863,
        peak_mean_minutes: 10.0,
        off_peak_mean_minutes: 10.0,
      },
    },
    pending_locations: {
      [lowDataKey]: { sample_count: 8, distinct_days: 3, reason: 'insufficient_samples' },
      [untrainedKey]: { sample_count: 22, distinct_days: 5, reason: 'pending_training' },
    },
  };
  const customModel = new WarehousePickupModel(customArtifact);

  // Trained & approved observed business location uses LightGBM!
  const trainedPred = customModel.predict(
    { pickup_lat: 10.78, pickup_lng: 106.68, business_owner_id: ownerId },
    assignedAt,
  );
  assert.equal(trainedPred.used_lightgbm, true);
  assert.equal(trainedPred.sample_source, 'observed');
  assert.equal(trainedPred.sample_count, 25);
  assert.equal(trainedPred.pickup_minutes, 10);

  // Low-data location (< 20 samples) uses 5m with reason insufficient_samples
  const lowPred = customModel.predict({ pickup_lat: 10.79, pickup_lng: 106.69 }, assignedAt);
  assert.equal(lowPred.used_lightgbm, false);
  assert.equal(lowPred.pickup_minutes, 5);
  assert.equal(lowPred.fallback_reason, 'insufficient_samples');
  assert.equal(lowPred.sample_count, 8);

  // Enough samples but not yet trained uses 5m with reason pending_training
  const untrainedPred = customModel.predict({ pickup_lat: 10.8, pickup_lng: 106.7 }, assignedAt);
  assert.equal(untrainedPred.used_lightgbm, false);
  assert.equal(untrainedPred.pickup_minutes, 5);
  assert.equal(untrainedPred.fallback_reason, 'pending_training');

  // Completely new location uses 5m with reason location_new
  const brandNew = customModel.predict({ pickup_lat: 10.75, pickup_lng: 106.65 }, assignedAt);
  assert.equal(brandNew.used_lightgbm, false);
  assert.equal(brandNew.pickup_minutes, 5);
  assert.equal(brandNew.fallback_reason, 'location_new');

  // Invalid coordinates / unzoned arrival time use 5m with invalid_input
  assert.equal(model.predict({ pickup_lat: undefined, pickup_lng: 106.7 }, assignedAt).fallback_reason, 'invalid_input');
  assert.equal(model.predict(coords(warehouses.warehouse_1), '2026-12-04T12:00:00').fallback_reason, 'invalid_input');
  assert.equal(model.predict(coords(warehouses.warehouse_1), 'invalidZ').fallback_reason, 'invalid_input');

  // Boundary quantization & invalid numeric outputs (<=0, >60, NaN, Infinity)
  assert.equal(toPickupMinutes(0.4), 1);
  assert.equal(toPickupMinutes(2.5), 3);
  assert.equal(toPickupMinutes(60), 60);
  for (const bad of [null, NaN, Infinity, -Infinity, -1, 0, 60.1]) {
    assert.equal(toPickupMinutes(bad), null);
  }
});

test('sample routes use existing travel model + unified pickup LightGBM to produce initial ETA', async () => {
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
    assert.equal(snapshot.pickup_sample_count, 24);
    assert.equal(snapshot.pickup_fallback_reason, null);
    assert.equal(snapshot.preparation_minutes, 0);
    assert.equal(snapshot.handoff_minutes, 5);
    const expectedTotal = snapshot.approach.travel_minutes + snapshot.pickup_minutes
      + snapshot.delivery.travel_minutes;
    assert.equal(snapshot.eta_target, 'delivery_arrival');
    assert.equal(snapshot.handoff_minutes, 5);
    assert.ok(Math.abs(snapshot.initial_total_minutes - expectedTotal) < 1e-10);
    assert.ok(Math.abs(snapshot.deadline_basis_minutes - (expectedTotal + 5)) < 1e-10);
    assert.ok(Math.abs(Date.parse(snapshot.initial_predicted_at) - now - expectedTotal * 60000) < 1);
  }
  const [first, second] = snapshots;
  assert.deepEqual(snapshots.map(eta => eta.pickup_minutes), [3, 10]);
  assert.ok(Math.abs(second.initial_total_minutes - first.initial_total_minutes - 7) < 1e-10);
  for (const expectedArrival of expectedArrivals) {
    assert.ok(Math.abs(expectedArrival - now - first.approach.travel_minutes * 60000) < 1);
  }
});

test('unsupported pickup point, broken model, and invalid prediction values fall back to 5m with clear metadata', async () => {
  const site = warehouses.warehouse_1;
  const original = await estimate(site);

  // 1. New/unsupported location
  const unsupported = await estimate({ lat: 10.8, lng: 106.67 }, { delivery: offMapRoute });
  assert.equal(unsupported.pickup_minutes, 5);
  assert.equal(unsupported.pickup_duration_source, 'default_5m');
  assert.equal(unsupported.pickup_fallback_reason, 'location_new');

  // 2. Model throws error
  const errored = await estimate(site, {
    getPickupPrediction: () => { throw new Error('fixture inference failure'); },
  });
  assert.equal(errored.pickup_minutes, 5);
  assert.equal(errored.pickup_duration_source, 'default_5m');
  assert.equal(errored.pickup_fallback_reason, 'inference_error');
  assert.deepEqual(errored.approach, original.approach);
  assert.deepEqual(errored.delivery, original.delivery);

  // 3. Invalid prediction values (negative, zero, NaN, Infinity, > 60)
  for (const bad of [-2, 0, NaN, Infinity, 61]) {
    const invalid = await estimate(site, {
      getPickupPrediction: () => ({
        used_lightgbm: true,
        pickup_minutes: bad,
        model_version: 'broken_v1',
      }),
    });
    assert.equal(invalid.pickup_minutes, 5);
    assert.equal(invalid.pickup_duration_source, 'default_5m');
    assert.equal(invalid.pickup_fallback_reason, 'invalid_prediction');
  }
});

test('registry falls back safely to bundled model when DB lookup fails or returns corrupt payload', async () => {
  clearPickupModelCache();
  const brokenClient = {
    rpc: () => ({ abortSignal: async () => ({ data: [{ version: 'bad', artifact: { broken: true } }], error: null }) }),
  };
  const pred = await predictUnifiedPickupDuration(brokenClient, coords(warehouses.warehouse_1), assignedAt);
  assert.equal(pred.used_lightgbm, true);
  assert.equal(pred.pickup_minutes, 3);
  clearPickupModelCache();
});

test('fixed ETA stays immutable when pickup model updates, while reassignment computes a new forecast', async () => {
  const previous = await estimate(warehouses.warehouse_1);
  // Updating model to return a different value MUST NOT alter an already committed snapshot.
  const cached = await estimate(warehouses.warehouse_1, {
    previous,
    getPickupPrediction: () => { assert.fail('must not recompute fixed ETA after model update'); },
  });
  assert.strictEqual(cached, previous);
  assert.equal(cached.pickup_minutes, 3);

  // Reassignment to a new driver runs a fresh prediction.
  const reassignedAt = new Date(now + 60_000).toISOString();
  const reassigned = await estimate(warehouses.warehouse_2, {
    previous,
    assignedAt: reassignedAt,
    driverId: 'new-fixture-driver',
  });
  assert.equal(reassigned.assigned_at, reassignedAt);
  assert.equal(reassigned.driver_id, 'new-fixture-driver');
  assert.equal(reassigned.pickup_minutes, 10);
});

for (const scenario of [undefined, 'peak', 'off_peak']) {
  test(`ETA v11 uses segment speeds on both legs at both warehouses: ${scenario ?? 'ordinary'}`, async () => {
    for (const [site, pickup] of [[warehouses.warehouse_1, 3], [warehouses.warehouse_2, 10]]) {
      const eta = await estimate(site, {scenario});
      const expected = scenario === 'peak' ? '2020-12-16T11:00:00.000Z'
        : scenario === 'off_peak' ? '2020-12-16T05:00:00.000Z' : assignedAt;
      assert.equal(eta.version, 11);
      assert.equal(eta.eta_target, 'delivery_arrival');
      assert.equal(eta.pickup_minutes, pickup);
      for (const [leg, source] of [[eta.approach, approach], [eta.delivery, delivery]]) {
        assert.equal(leg.forecast_at, expected);
        assert.equal(leg.travel_duration_source, 'segment_speed_lightgbm_v1');
        assert.equal(leg.travel_minutes, buildTrafficProfile(source, expected).travel_minutes);
        assert.ok(leg.speed_profile.length > 0);
      }
      const total = eta.approach.travel_minutes + pickup + eta.delivery.travel_minutes;
      assert.equal(eta.initial_total_minutes, total);
      assert.equal(eta.deadline_basis_minutes, total + 5);
      assert.equal(Date.parse(eta.predicted_at), Math.trunc(now + total * 60000));
    }
  });
}
