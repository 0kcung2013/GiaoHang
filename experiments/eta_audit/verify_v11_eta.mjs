// Kiểm chứng ETA v11 bằng đúng mã máy chủ (_shared/delivery_eta.mjs) với tuyến OSRM thật.
// Không ghi cơ sở dữ liệu. Mô hình lấy hàng được nạp qua resolveActivePickupModel với một
// client giả trả về artifact; artifact này trùng MD5 payload với bản đang active trên Supabase.
// Gọi router.project-osrm.org tối đa 1 yêu cầu/giây, chỉ gửi tọa độ mẫu.
import {mkdirSync, writeFileSync} from 'node:fs';
import {calculateEta} from '../../supabase/functions/_shared/delivery_eta.mjs';
import {roadRoute} from '../../supabase/functions/_shared/delivery_eta.mjs';
import {pickupDemoModel} from '../../supabase/functions/_shared/delivery_eta_lightgbm_demo_data.mjs';
import {predictUnifiedPickupDuration, clearPickupModelCache} from '../../supabase/functions/_shared/delivery_eta_pickup_registry.mjs';

const out = new URL('../../output/eta_audit_2026_12_17/', import.meta.url);
mkdirSync(out, {recursive: true});
const registry = {rpc: () => Promise.resolve({data: [{artifact: pickupDemoModel, version: pickupDemoModel.version}]})};
const getPickupPrediction = (order, arrival) => predictUnifiedPickupDuration(registry, order, arrival);

let last = 0;
const routeCache = new Map();
async function getRoute(from, to) {
  const key = `${from}|${to}`;
  if (!routeCache.has(key)) {
    const wait = 1100 - (Date.now() - last);
    if (wait > 0) await new Promise(r => setTimeout(r, wait));
    last = Date.now();
    routeCache.set(key, await roadRoute(from, to));
  }
  return routeCache.get(key);
}

const W1 = {lat: 10.8909426410856, lng: 106.701318121305};
const W2 = {lat: 10.89104, lng: 106.70141};
const driverAt = (lat, lng) => ({current_lat: lat, current_lng: lng, location_updated_at: new Date().toISOString()});
const scenarios = [
  {name: 'Kho 1 · demo cao điểm 18h', pickup: W1, drop: [10.8700, 106.8030], key: 'peak', driver: driverAt(10.8840, 106.6950)},
  {name: 'Kho 1 · demo thấp điểm 12h', pickup: W1, drop: [10.8700, 106.8030], key: 'off_peak', driver: driverAt(10.8840, 106.6950)},
  {name: 'Kho 1 · đơn thường (giờ hiện tại)', pickup: W1, drop: [10.8700, 106.8030], key: null, driver: driverAt(10.8840, 106.6950)},
  {name: 'Kho 2 · demo thấp điểm 12h', pickup: W2, drop: [10.8700, 106.8030], key: 'off_peak', driver: driverAt(10.8840, 106.6950)},
  {name: 'Điểm lấy chưa có dữ liệu · demo 12h', pickup: {lat: 10.8500, lng: 106.7600}, drop: [10.8700, 106.8030], key: 'off_peak', driver: driverAt(10.8450, 106.7550)},
  {name: 'Ngoài vùng mô hình (Bình Dương)', pickup: {lat: 11.0050, lng: 106.6550}, drop: [10.9800, 106.6700], key: null, driver: driverAt(11.0000, 106.6500)},
];

const results = [];
for (const s of scenarios) {
  clearPickupModelCache();
  const assignedAt = new Date().toISOString();
  const order = {driver_id: '00000000-0000-4000-8000-000000000001', status: 'assigned', traffic_demo_key: s.key,
    pickup_lat: s.pickup.lat, pickup_lng: s.pickup.lng, delivery_lat: s.drop[0], delivery_lng: s.drop[1]};
  const eta = await calculateEta({order, driver: s.driver, assignedAt, getRoute, getPickupPrediction});
  const leg = l => ({km: +(l.distance_meters/1000).toFixed(2), osrm_min: +(l.osrm_seconds/60).toFixed(2),
    lgbm_min: +l.travel_minutes.toFixed(2), source: l.travel_duration_source, sections: l.speed_profile?.length ?? 0,
    speed_min: l.speed_profile?.length ? Math.min(...l.speed_profile.map(x => x.speed_kmh)) : null,
    speed_max: l.speed_profile?.length ? Math.max(...l.speed_profile.map(x => x.speed_kmh)) : null,
    fallback: l.fallback_reason ?? null});
  const row = {scenario: s.name, version: eta.version, travel_model: eta.model_version, ai_clock_at: eta.ai_clock_at,
    approach: leg(eta.approach), delivery: leg(eta.delivery),
    pickup_minutes: eta.pickup_minutes, pickup_source: eta.pickup_duration_source,
    pickup_model: eta.pickup_model_version ?? null, pickup_fallback: eta.pickup_fallback_reason ?? null,
    total_minutes: +eta.initial_total_minutes.toFixed(2), deadline_buffer: eta.deadline_buffer_minutes};
  results.push({...row, snapshot: eta});
  console.log(JSON.stringify(row));
}
writeFileSync(new URL('v11_eta_scenarios.json', out), JSON.stringify(results, null, 2));
