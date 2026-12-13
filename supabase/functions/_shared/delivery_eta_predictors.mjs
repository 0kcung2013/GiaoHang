import { predictWarehousePickup } from './delivery_eta.mjs';
import { pickupDemoModel, travelDemoModel } from './delivery_eta_lightgbm_demo_data.mjs';
import { WarehousePickupModel } from './delivery_eta_pickup_model.mjs';
import { TravelDurationModel } from './delivery_eta_travel_model.mjs';

let demoPredictors;

export function etaPredictors(client, order, demoEnabled) {
  if (demoEnabled === 'true' && ['peak', 'off_peak'].includes(order.traffic_demo_key)) {
    if (!demoPredictors) {
      const pickup = new WarehousePickupModel(pickupDemoModel);
      const travel = new TravelDurationModel(travelDemoModel);
      demoPredictors = {
        getPickupPrediction: (candidate, arrival) => pickup.predict(candidate, arrival),
        getTravelPrediction: (route, departure) => travel.predict(route, departure),
      };
    }
    return demoPredictors;
  }
  return {
    getPickupPrediction: (candidate, arrival) => predictWarehousePickup(client, candidate, arrival),
  };
}
