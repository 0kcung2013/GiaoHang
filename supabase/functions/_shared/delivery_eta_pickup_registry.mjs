import { pickupDemoModel } from './delivery_eta_lightgbm_demo_data.mjs';
import { WarehousePickupModel } from './delivery_eta_pickup_model.mjs';

const CACHE_TTL_MS = 5 * 60 * 1000;
const DB_FETCH_TIMEOUT_MS = 1000;
const DEFAULT_PICKUP_MINUTES = 5;

let bundledModel = null;
let cached = {
  model: null,
  version: null,
  expiresAt: 0,
};

function getBundledModel() {
  if (!bundledModel) {
    try {
      bundledModel = new WarehousePickupModel(pickupDemoModel);
    } catch {
      bundledModel = null;
    }
  }
  return bundledModel;
}

export function clearPickupModelCache() {
  cached = { model: null, version: null, expiresAt: 0 };
}

/**
 * Resolve the active unified LightGBM pickup model from Supabase with an isolate TTL cache.
 * Falls back cleanly to the bundled unified model (preserving the two demo warehouses)
 * if the database lookup fails or returns an invalid artifact.
 */
export async function resolveActivePickupModel(client, now = Date.now()) {
  if (cached.model && now < cached.expiresAt) {
    return cached.model;
  }

  if (client && typeof client.rpc === 'function') {
    try {
      const rpcCall = client.rpc('get_active_pickup_duration_model');
      const response = typeof rpcCall?.abortSignal === 'function'
        ? await rpcCall.abortSignal(AbortSignal.timeout(DB_FETCH_TIMEOUT_MS))
        : await rpcCall;
      const row = Array.isArray(response?.data) ? response.data[0] : response?.data;
      if (!response?.error && row?.artifact) {
        const parsed = new WarehousePickupModel(row.artifact);
        cached = {
          model: parsed,
          version: row.version ?? parsed.metadata.version,
          expiresAt: now + CACHE_TTL_MS,
        };
        return parsed;
      }
    } catch {
      // Do not fail ETA computation if model registry lookup temporarily fails.
    }
  }

  const fallback = getBundledModel();
  if (fallback) {
    cached = {
      model: fallback,
      version: fallback.metadata.version,
      expiresAt: now + Math.min(CACHE_TTL_MS, 60_000),
    };
    return fallback;
  }
  return null;
}

export async function predictUnifiedPickupDuration(client, order, expectedArrival, now = Date.now()) {
  const model = await resolveActivePickupModel(client, now);
  if (!model) {
    return {
      used_lightgbm: false,
      pickup_minutes: DEFAULT_PICKUP_MINUTES,
      model_version: null,
      sample_source: null,
      sample_count: null,
      fallback_reason: 'model_unavailable',
    };
  }
  return model.predict(order, expectedArrival);
}
