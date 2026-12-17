import { calculateEta } from '../../../supabase/functions/_shared/delivery_eta.mjs';
import { WarehousePickupModel } from '../../../supabase/functions/_shared/delivery_eta_pickup_model.mjs';

const el = id => document.getElementById(id);
const data = JSON.parse(el('demo-data').textContent);
const pickup = new WarehousePickupModel(data.pickup);
const decimal = digits => new Intl.NumberFormat('vi-VN', {
  minimumFractionDigits: digits, maximumFractionDigits: digits,
});
const short = decimal(1);
const precise = decimal(2);
const time = new Intl.DateTimeFormat('vi-VN', {
  timeZone: 'Asia/Ho_Chi_Minh', hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
});
const clock = instant => time.format(new Date(instant));
const show = (id, value) => { el(id).textContent = value; };
const colors = { approach: '#047a87', pickup: '#9a5615', delivery: '#354ca0' };
let scenario = data.scenarios[0];
let runNumber = 0;

function drawMap() {
  const canvas = el('route-map');
  const { width, height } = canvas.getBoundingClientRect();
  if (!width || !height) return;
  const scale = Math.min(window.devicePixelRatio || 1, 2);
  canvas.width = Math.round(width * scale);
  canvas.height = Math.round(height * scale);
  const context = canvas.getContext('2d');
  context.scale(scale, scale);
  context.lineCap = 'round';
  context.lineJoin = 'round';

  const [west, south, east, north] = data.map.bounds;
  const mapAspect = (east - west) * Math.cos((north + south) * Math.PI / 360) / (north - south);
  const zoom = Math.min((width - 18) / mapAspect, height - 24);
  const mapWidth = zoom * mapAspect;
  const left = (width - mapWidth) / 2;
  const top = (height - zoom) / 2;
  const plot = ([lng, lat]) => [
    left + (lng - west) / (east - west) * mapWidth,
    top + (north - lat) / (north - south) * zoom,
  ];
  const path = (coordinates, color, strokeWidth) => {
    context.beginPath();
    for (const [index, point] of coordinates.entries()) {
      const [x, y] = plot(point);
      if (index === 0) context.moveTo(x, y);
      else context.lineTo(x, y);
    }
    context.strokeStyle = color;
    context.lineWidth = strokeWidth;
    context.stroke();
  };
  const streetLayer = (roads, color, strokeWidth) => {
    context.beginPath();
    for (let index = 0; index < roads.length; index += 4) {
      context.moveTo(left + roads[index] / 4096 * mapWidth, top + roads[index + 1] / 4096 * zoom);
      context.lineTo(left + roads[index + 2] / 4096 * mapWidth, top + roads[index + 3] / 4096 * zoom);
    }
    context.strokeStyle = color;
    context.lineWidth = strokeWidth;
    context.stroke();
  };
  streetLayer(data.map.minor, '#cad6cf', 0.8);
  streetLayer(data.map.major, '#aabdb5', 1.5);

  for (const key of ['approach', 'delivery']) {
    path(scenario.routes[key].points, '#ffffff', 10);
    path(scenario.routes[key].points, colors[key], 5);
  }
  const pin = (point, label, color) => {
    const [x, y] = plot(point);
    context.beginPath();
    context.arc(x, y, 8, 0, Math.PI * 2);
    context.fillStyle = color;
    context.fill();
    context.strokeStyle = '#ffffff';
    context.lineWidth = 3;
    context.stroke();

    context.font = '600 13px "Segoe UI", sans-serif';
    const labelWidth = context.measureText(label).width + 16;
    const boxX = Math.max(5, Math.min(x - labelWidth / 2, width - labelWidth - 5));
    const boxY = y - 39;
    context.beginPath();
    context.roundRect(boxX, boxY, labelWidth, 25, 5);
    context.fillStyle = '#ffffff';
    context.fill();
    context.strokeStyle = '#cfdbd5';
    context.lineWidth = 1;
    context.stroke();
    context.fillStyle = '#152b35';
    context.textBaseline = 'middle';
    context.fillText(label, boxX + 8, boxY + 12.5);
  };
  pin(scenario.driver, 'Tài xế', colors.approach);
  pin(scenario.pickup, scenario.label, colors.pickup);
  pin(scenario.dropoff, 'Điểm giao', colors.delivery);
}

async function forecast() {
  if (!el('accept-time').checkValidity()) {
    show('error', 'Nhập giờ theo dạng HH:mm, ví dụ 17:55.');
    return;
  }
  const token = ++runNumber;
  const current = scenario;
  const assignedAt = `2026-12-04T${el('accept-time').value}:00+07:00`;
  const [pickup_lng, pickup_lat] = current.pickup;
  const [delivery_lng, delivery_lat] = current.dropoff;
  const [current_lng, current_lat] = current.driver;
  show('error', '');
  let routeIndex = 0;
  try {
    const result = await calculateEta({
      order: { driver_id: 'demo-driver', status: 'assigned', pickup_lng, pickup_lat, delivery_lng, delivery_lat },
      driver: { current_lng, current_lat, location_updated_at: assignedAt },
      assignedAt, now: Date.parse(assignedAt),
      getRoute: async () => [current.routes.approach, current.routes.delivery][routeIndex++],
      getPickupPrediction: (order, instant) => pickup.predict(order, instant),
    });
    if (token !== runNumber) return;
    show('eta', clock(result.initial_predicted_at));
    show('deadline', clock(Date.parse(result.initial_predicted_at) + (result.handoff_minutes + result.deadline_buffer_minutes) * 60000));
    show('total', short.format(result.initial_total_minutes));
    show('accept-label', clock(assignedAt));
    show('approach-osrm', short.format(result.approach.baseline_minutes));
    show('delivery-osrm', short.format(result.delivery.baseline_minutes));
    show('approach-ai', short.format(result.approach.travel_minutes));
    show('delivery-ai', short.format(result.delivery.travel_minutes));
    show('pickup-ai', result.pickup_minutes);
    show('pickup-clock', clock(Date.parse(assignedAt) + result.approach.travel_minutes * 60000));
    show('delivery-clock', clock(Date.parse(assignedAt) + (result.approach.travel_minutes + result.pickup_minutes) * 60000));
    show('approx-distance', short.format((result.approach.distance_meters + result.delivery.distance_meters) / 1000));
    show('approach-source', result.approach.used_ai ? 'LightGBM' : 'OSRM dự phòng');
    show('delivery-source', result.delivery.used_ai ? 'LightGBM' : 'OSRM dự phòng');
    show('pickup-source', result.pickup_duration_source === 'warehouse_pickup_lightgbm_v1' ? 'LightGBM' : 'Mặc định');
    const resultCard = el('results');
    resultCard.dataset.warehouse = current.id;
    resultCard.dataset.rendered = 'true';
    resultCard.dataset.calculation = JSON.stringify(result);
  } catch {
    if (token === runNumber) show('error', 'Không tính được ETA cho kịch bản này.');
  }
}

for (const button of document.querySelectorAll('[data-select-warehouse]')) {
  button.addEventListener('click', () => {
    scenario = data.scenarios.find(item => item.id === button.dataset.selectWarehouse);
    for (const peer of document.querySelectorAll('[data-select-warehouse]')) {
      peer.setAttribute('aria-pressed', String(peer === button));
    }
    drawMap();
    forecast();
  });
}
el('controls').addEventListener('submit', event => {
  event.preventDefault();
  forecast();
});
el('accept-time').addEventListener('change', forecast);
new ResizeObserver(drawMap).observe(el('route-map'));
show('mae-route', precise.format(data.travelBenchmark.segment.mae_minutes));
show('mae-osrm', precise.format(data.travelBenchmark.osrm.mae_minutes));
show('mae-pickup', precise.format(data.pickupBenchmark.demo_evaluation.overall.lightgbm.mae_minutes));
show('route-test-count', data.travelBenchmark.test);
show('pickup-test-count', data.pickupBenchmark.demo_evaluation.overall.sample_count);
forecast();
