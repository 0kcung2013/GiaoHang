// Export exact production features, without using OSRM time as the training target.
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {roadRoute} from '../../supabase/functions/_shared/delivery_eta.mjs';
import {buildRouteSpeedProfile} from '../../supabase/functions/_shared/delivery_eta_speed_profile.mjs';
const root=new URL('../../output/eta_simulation/',import.meta.url);
const read=p=>readFileSync(new URL(p,root),'utf8');
const rows=[];
for (const line of read('osrm_predictions.csv').trim().split(/\r?\n/).slice(1)){
  const [id,at]=line.split(',');
  const src=JSON.parse(read('osrm_routes/'+id+'.json'));
  const route=src.routes[0], c=route.geometry.coordinates;
  const r=await roadRoute(c[0],c.at(-1),async()=>({ok:true,json:async()=>src}));
  const leg=buildRouteSpeedProfile(r,at);
  assert.ok(leg?.used_ai && leg.all_sections_ai);
  const parts=leg.speed_profile.map(s=>[s.end_meters-s.start_meters,s.speed_kmh,...s.features]);
  assert.ok(Math.abs(parts.reduce((a,[m])=>a+m,0)-route.distance)<1e-5);
  assert.ok(Math.abs(parts.reduce((a,[m,v])=>a+m*3.6/v,0)-leg.travel_minutes*60)<1e-5);
  rows.push({id,at,meters:route.distance,osrm:route.duration,seconds:leg.travel_minutes*60,
    aligned:r.annotation_nodes.length===c.length,parts});
}
assert.equal(rows.length,160);
writeFileSync(new URL('segment_ai/audit_profiles.json',root),JSON.stringify(rows));
