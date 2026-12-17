import { predictUnifiedPickupDuration } from './delivery_eta_pickup_registry.mjs';

// Both traffic scenarios use the same segment model as ordinary orders.
export function etaPredictors(client) {
  return {
    getPickupPrediction: (order, arrival) => predictUnifiedPickupDuration(client, order, arrival),
  };
}
