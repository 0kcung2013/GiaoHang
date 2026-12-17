// Replay frozen OSRM responses without network calls, fitting or GPS history.
import assert from 'node:assert/strict';
import {readFileSync, writeFileSync} from 'node:fs';
import {roadRoute} from '../../supabase/functions/_shared/delivery_eta.mjs';
import {buildRouteSpeedProfile} from '../../supabase/functions/_shared/delivery_eta_speed_profile.mjs';
import {modelMetadata} from '../../supabase/functions/_shared/delivery_eta_sim_data.mjs';
import {EtaCorrectionModel} from '../../supabase/functions/_shared/delivery_eta_sim_model.mjs';

const root = new URL('../../output/eta_simulation/', import.meta.url);
const read = name => readFileSync(new URL(name, root), 'utf8');
const json = name => JSON.parse(read(name));
// Numeric exports with unquoted column values.
function* rows(name) {
  const [header, ...data] = read(name).trim().split(/\r?\n/);
  const keys = header.split(',');
  for (const line of data) {
    const values = line.split(',');
    assert.equal(values.length, keys.length);
    yield Object.fromEntries(keys.map((key, i) => [key, values[i]]));
  }
}
const mean = xs => xs.reduce((a,b) => a+b,0) / xs.length;
const model = new EtaCorrectionModel(modelMetadata);
const predict = x => Math.min(50,Math.max(15,model.predict(x)));
const splits = new Map(), errors = [];
for (const row of rows('segment_ai/training_speeds.csv')) {
  const {road_id, split} = row;
  assert.equal(row.label_source, 'synthetic');
  assert.equal(splits.get(road_id) ?? split, split);
  splits.set(road_id, split);
  if (split === 'test') {
    errors.push(Math.abs(predict(modelMetadata.feature_names.map(k => Number(row[k]))) - Number(row.speed_kmh)));
  }
}
assert.equal(errors.length,32400);
const pair = (a,b) => a<b ? a+':'+b : b+':'+a;
function overlaps(nodes) {
  assert.ok(nodes.length>1);
  return nodes.slice(1).some((n,i)=> ['train','validation'].includes(splits.get(pair(nodes[i],n))));
}
const reserved = json('segment_ai/reserved_routes.json');
assert.equal(reserved.length,80);
for (const row of reserved) assert.ok(!overlaps(row.route.legs[0].annotation.nodes));
const labels = [...rows('segment_ai/held_out_routes.csv')];
const held = json('segment_ai/held_out_route_features.json');
assert.equal(held.length,240);
const heldErrors = held.map(({route_id,hour,sections},i)=>{
  const row = labels[i];
  assert.equal(row.route_id,route_id);
  assert.equal(+row.hour,hour);
  const seconds = sections.reduce((sum,s)=>sum+s.meters*3.6/(Math.round(predict(s.features)*10)/10),0);
  return Math.abs(seconds - Number(row.actual_seconds));
});
const cases = [];
for (const row of rows('osrm_predictions.csv')) {
  const src=json('osrm_routes/'+row.route_id+'.json');
  const first=src.routes[0], c=first.geometry.coordinates;
  const shared=overlaps(first.legs[0].annotation.nodes);
  const r=await roadRoute(c[0],c.at(-1),async()=>({ok:true,json:async()=>src}));
  const leg=buildRouteSpeedProfile(r,row.departure_at);
  assert.ok(leg?.used_ai && leg.all_sections_ai);
  assert.equal(r.osrm_seconds,+row.baseline_s);
  cases.push({id:row.route_id,at:row.departure_at,shared,
    reference:+row.simulated_travel_s/60,osrm:r.osrm_seconds/60,segment:leg.travel_minutes});
}
assert.equal(cases.length,160);
function score(group){
  const metrics = key=>{
    const errors=group.map(v=>Math.abs(v[key]-v.reference));
    return {mae_minutes:mean(errors),rmse_minutes:Math.sqrt(mean(errors.map(e=>e**2)))};
  };
  const osrm=metrics('osrm'), segment=metrics('segment');
  return {test:group.length,osrm,segment,reduction:100*(1-segment.mae_minutes/osrm.mae_minutes)};
}
const independent=cases.filter(v=>!v.shared);
const by=(key)=>[...new Set(independent.map(v=>v[key]))].sort().map(id=>{
  const group=independent.filter(v=>v[key]===id).sort((a,b)=>a.at.localeCompare(b.at));
  return {id,...score(group),rows:group};
});
const byRoute=by('id');
assert.ok(byRoute.length>0 && byRoute.every(g=>g.test===4));
const report={model:modelMetadata.version,labels:'synthetic',speedMae:mean(errors),
  heldMaeSeconds:mean(heldErrors),constantMaeSeconds:mean(labels.map(r=>Math.abs(r.baseline_25_seconds-r.actual_seconds))),
  all:score(cases),...score(independent),byRoute,byTime:by('at').map(({rows,...g})=>g)};
writeFileSync(new URL('segment_ai/osrm_segment_report.json',root),JSON.stringify(report,null,2)+'\n');
console.log({...report,byRoute:byRoute.map(r=>[r.id,r.osrm.mae_minutes,r.segment.mae_minutes])});
