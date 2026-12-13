import { EtaCorrectionModel } from './delivery_eta_sim_model.mjs';
import { supportsSpeedSimulation } from './delivery_eta_sim_segment_speeds.mjs';

export class TravelDurationModel {
  constructor(metadata) {
    if (metadata.target !== 'travel_minutes' || metadata.sample_source !== 'synthetic') {
      throw new Error('INVALID_SYNTHETIC_TRAVEL_MODEL');
    }
    this.metadata = metadata;
    this.model = new EtaCorrectionModel(metadata);
  }

  features(route, at) {
    const instant = Date.parse(at);
    const geometry = { coordinates: route.points };
    if (!Number.isFinite(instant) || !Array.isArray(route.points) || route.points.length < 2
      || !supportsSpeedSimulation({ geometry })) return null;

    const local = new Date(instant + 7 * 60 * 60 * 1000);
    const weekday = local.getUTCDay();
    return [
      route.osrm_seconds / 60,
      route.distance_meters / 1000,
      local.getUTCHours() * 60 + local.getUTCMinutes(),
      Number(weekday === 0 || weekday === 6),
    ];
  }

  predict(route, at) {
    const features = this.features(route, at);
    if (!features || !features.every(Number.isFinite)) return null;
    if (!this.metadata.bounds.every(([low, high], index) => (
      features[index] >= low && features[index] <= high
    ))) return null;

    const minutes = this.model.predict(features);
    if (!(minutes > 0)) return null;
    return { travel_minutes: minutes, model_version: this.metadata.version };
  }
}
