import { EtaCorrectionModel } from './delivery_eta_sim_model.mjs';

const localOffsetMs = 7 * 60 * 60 * 1000;
const warehouseTolerance = 0.000001;

export function toPickupMinutes(rawMinutes) {
  if (!Number.isFinite(rawMinutes) || rawMinutes <= 0 || rawMinutes > 60) return null;
  return Math.max(1, Math.round(rawMinutes));
}

export class WarehousePickupModel {
  constructor(metadata) {
    if (metadata.target !== 'pickup_minutes' || metadata.sample_source !== 'synthetic') {
      throw new Error('INVALID_SYNTHETIC_PICKUP_MODEL');
    }
    this.metadata = metadata;
    this.model = new EtaCorrectionModel(metadata);
  }

  prepare(order, expectedArrival) {
    const lat = order?.pickup_lat;
    const lng = order?.pickup_lng;
    if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;
    if (typeof expectedArrival !== 'string' || !/(Z|[+-]\d\d:\d\d)$/.test(expectedArrival)) return null;
    const instant = Date.parse(expectedArrival);
    if (!Number.isFinite(instant)) return null;
    const warehouse = this.metadata.warehouses.find(site =>
      Math.abs(lat - site.lat) <= warehouseTolerance && Math.abs(lng - site.lng) <= warehouseTolerance
    );
    if (!warehouse) return null;

    const local = new Date(instant + localOffsetMs);
    const mondayBasedDay = (local.getUTCDay() + 6) % 7;
    const features = [
      Number(warehouse.key === 'warehouse_1'),
      Number(warehouse.key === 'warehouse_2'),
      local.getUTCHours() * 60 + local.getUTCMinutes(),
      ...Array.from({ length: 7 }, (_, day) => Number(day === mondayBasedDay)),
    ];
    return { warehouse, features };
  }

  predict(order, expectedArrival) {
    const input = this.prepare(order, expectedArrival);
    if (!input) return null;
    const minutes = toPickupMinutes(this.model.predict(input.features));
    if (minutes === null) return null;
    return {
      pickup_minutes: minutes,
      model_version: this.metadata.version,
      sample_source: this.metadata.sample_source,
      sample_count: input.warehouse.sample_count,
    };
  }
}
