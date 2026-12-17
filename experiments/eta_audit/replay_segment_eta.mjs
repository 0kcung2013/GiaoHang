// Kiểm toán ETA 17/12/2026: phát lại 160 trường hợp OSRM đã lưu bằng đúng mã máy chủ.
// Chỉ đọc dữ liệu cũ, không gọi mạng, chỉ ghi vào output/eta_audit_2026_12_17/.
import assert from 'node:assert/strict';
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {roadRoute} from '../../supabase/functions/_shared/delivery_eta.mjs';
import {buildRouteSpeedProfile} from '../../supabase/functions/_shared/delivery_eta_speed_profile.mjs';

const src = new URL('../../output/eta_simulation/', import.meta.url);
const out = new URL('../../output/eta_audit_2026_12_17/', import.meta.url);
mkdirSync(out, {recursive: true});
const read = p => readFileSync(new URL(p, src), 'utf8');
const rows = [];
for (const line of read('osrm_predictions.csv').trim().split(/\r?\n/).slice(1)) {
  const [id, at] = line.split(',');
  const body = JSON.parse(read(`osrm_routes/${id}.json`));
  const route = body.routes[0], c = route.geometry.coordinates;
  const r = await roadRoute(c[0], c.at(-1), async () => ({ok: true, json: async () => body}));
  const leg = buildRouteSpeedProfile(r, at);
  assert.ok(leg?.used_ai && leg.all_sections_ai);
  rows.push({route_id: id, departure_at: at, osrm_s: route.duration, meters: route.distance,
    segment_s: leg.travel_minutes * 60,
    // [mét, vận tốc dự đoán đã làm tròn, ...8 đặc trưng]
    parts: leg.speed_profile.map(s => [s.end_meters - s.start_meters, s.speed_kmh, ...s.features])});
}
assert.equal(rows.length, 160);
writeFileSync(new URL('replay_profiles.json', out), JSON.stringify(rows));
console.log('replayed', rows.length, 'cases');
