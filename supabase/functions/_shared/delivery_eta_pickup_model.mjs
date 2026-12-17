import { EtaCorrectionModel } from './delivery_eta_sim_model.mjs';

const LOCAL_OFFSET_MS = 7 * 60 * 60 * 1000;
const WAREHOUSE_TOLERANCE = 0.000001;
const DEFAULT_PICKUP_MINUTES = 5;
const DEFAULT_PEAK_HOURS = new Set([7, 8, 17, 18]);
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const DEMO_WAREHOUSES = [
  { key: 'warehouse_1', lat: 10.8909426410856, lng: 106.701318121305 },
  { key: 'warehouse_2', lat: 10.89104, lng: 106.70141 },
];

/**
 * Round half away from zero to 4 decimal places to match PostgreSQL round(numeric, 4)
 * and Python Decimal(..., ROUND_HALF_UP).
 */
export function roundCoord4dp(value) {
  const sign = value < 0 ? -1 : 1;
  const scaled = Math.floor(Math.abs(value) * 10000 + 0.5 + 1e-12);
  const rounded = (sign * scaled) / 10000;
  const normalized = Object.is(rounded, -0) ? 0 : rounded;
  return normalized.toFixed(4);
}

/**
 * Deterministic, non-fuzzy pickup location identity.
 * Priority:
 * 1. Configured demo warehouses (exact +/- 0.000001 deg).
 * 2. Stable business-scoped key: biz:<business_owner_id>@<lat_4dp>,<lng_4dp>.
 * 3. Tight ~11m grid key for non-business orders: loc:<lat_4dp>,<lng_4dp>.
 */
export function pickupLocationKey(order) {
  const lat = order?.pickup_lat;
  const lng = order?.pickup_lng;
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;

  for (const site of DEMO_WAREHOUSES) {
    if (
      Math.abs(lat - site.lat) <= WAREHOUSE_TOLERANCE &&
      Math.abs(lng - site.lng) <= WAREHOUSE_TOLERANCE
    ) {
      return site.key;
    }
  }

  const coord = `${roundCoord4dp(lat)},${roundCoord4dp(lng)}`;
  const owner = typeof order?.business_owner_id === 'string'
    ? order.business_owner_id.trim().toLowerCase()
    : '';
  if (owner && UUID_RE.test(owner)) {
    return `biz:${owner}@${coord}`;
  }
  return `loc:${coord}`;
}

export function toPickupMinutes(rawMinutes) {
  if (!Number.isFinite(rawMinutes) || rawMinutes <= 0 || rawMinutes > 60) return null;
  return Math.max(1, Math.min(60, Math.floor(rawMinutes + 0.5)));
}

export class WarehousePickupModel {
  constructor(metadata) {
    if (
      !metadata ||
      metadata.target !== 'pickup_minutes' ||
      !metadata.locations ||
      typeof metadata.locations !== 'object' ||
      !Array.isArray(metadata.feature_names) ||
      typeof metadata.version !== 'string' ||
      !metadata.version.trim()
    ) {
      throw new Error('INVALID_PICKUP_MODEL');
    }
    this.metadata = metadata;
    this.peakHours = new Set(
      Array.isArray(metadata.peak_hours) ? metadata.peak_hours : DEFAULT_PEAK_HOURS,
    );
    this.model = new EtaCorrectionModel(metadata);
  }

  prepare(order, expectedArrival) {
    const locationKey = pickupLocationKey(order);
    if (!locationKey) return null;
    if (typeof expectedArrival !== 'string' || !/(Z|[+-]\d\d:\d\d)$/.test(expectedArrival)) {
      return null;
    }
    const instant = Date.parse(expectedArrival);
    if (!Number.isFinite(instant)) return null;

    const profile = this.metadata.locations[locationKey];
    if (!profile) {
      const pending = this.metadata.pending_locations?.[locationKey];
      return {
        supported: false,
        locationKey,
        fallback_reason: pending?.reason ?? 'location_new',
        sample_count: Number.isInteger(pending?.sample_count) ? pending.sample_count : 0,
      };
    }

    const local = new Date(instant + LOCAL_OFFSET_MS);
    const minuteOfDay = local.getUTCHours() * 60 + local.getUTCMinutes();
    const dayOfWeek = (local.getUTCDay() + 6) % 7; // 0=Mon .. 6=Sun
    const isWeekend = dayOfWeek >= 5 ? 1 : 0;
    const isPeak = this.peakHours.has(local.getUTCHours()) ? 1 : 0;
    const slotMean = isPeak === 1 ? profile.peak_mean_minutes : profile.off_peak_mean_minutes;

    const features = [
      minuteOfDay,
      dayOfWeek,
      isWeekend,
      isPeak,
      Number(profile.mean_minutes),
      Number(profile.median_minutes),
      Number(profile.std_minutes),
      Number(slotMean),
      Math.log1p(Number(profile.sample_count)),
    ];

    if (!features.every(Number.isFinite)) return null;
    return { supported: true, locationKey, profile, features };
  }

  predict(order, expectedArrival) {
    const input = this.prepare(order, expectedArrival);
    if (!input) {
      return {
        used_lightgbm: false,
        pickup_minutes: DEFAULT_PICKUP_MINUTES,
        model_version: this.metadata.version,
        sample_source: null,
        sample_count: null,
        fallback_reason: 'invalid_input',
      };
    }

    if (!input.supported) {
      return {
        used_lightgbm: false,
        pickup_minutes: DEFAULT_PICKUP_MINUTES,
        model_version: this.metadata.version,
        sample_source: null,
        sample_count: input.sample_count,
        fallback_reason: input.fallback_reason,
      };
    }

    let rawMinutes;
    try {
      rawMinutes = this.model.predict(input.features);
    } catch {
      return {
        used_lightgbm: false,
        pickup_minutes: DEFAULT_PICKUP_MINUTES,
        model_version: this.metadata.version,
        sample_source: null,
        sample_count: input.profile.sample_count ?? null,
        fallback_reason: 'inference_error',
      };
    }

    const minutes = toPickupMinutes(rawMinutes);
    if (minutes === null) {
      return {
        used_lightgbm: false,
        pickup_minutes: DEFAULT_PICKUP_MINUTES,
        model_version: this.metadata.version,
        sample_source: null,
        sample_count: input.profile.sample_count ?? null,
        fallback_reason: 'invalid_prediction',
      };
    }

    return {
      used_lightgbm: true,
      pickup_minutes: minutes,
      model_version: this.metadata.version,
      sample_source: input.profile.sample_source ?? this.metadata.sample_source ?? null,
      sample_count: input.profile.sample_count ?? null,
      fallback_reason: null,
    };
  }
}
