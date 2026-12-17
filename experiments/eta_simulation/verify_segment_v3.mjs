// v3: tree parity, profile invariants and regenerated Dart fixtures from the
// installed Edge runtime (the code that runs on the server).
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {performance} from 'node:perf_hooks';
import {EtaCorrectionModel} from '../../supabase/functions/_shared/delivery_eta_sim_model.mjs';
import {buildEtaProfile} from '../../supabase/functions/_shared/delivery_eta_sim_profile.mjs';
import {modelMetadata,roadContext} from '../../supabase/functions/_shared/delivery_eta_sim_data.mjs';
import {distance} from '../../supabase/functions/_shared/delivery_eta_sim_features.mjs';

const read=p=>JSON.parse(readFileSync(p,'utf8'));
const out='output/eta_simulation/segment_v3',fixtures='packages/giaohang_mobile/test/fixtures';
assert.equal(modelMetadata.version,'hcm_synthetic_segment_speed_v3');
const model=new EtaCorrectionModel(modelMetadata);
let maximum=0;
for(const v of read(out+'/parity_vectors.json')) maximum=Math.max(maximum,Math.abs(model.predict(v.features)-v.expected_speed_kmh));
assert.ok(maximum<1e-8,`tree parity ${maximum}`);

const timings=[];
const profiles=read('output/eta_simulation/parity_routes.json').map(f=>{
  const tick=performance.now(),p=buildEtaProfile(f.route,f.at,model,roadContext);
  timings.push(performance.now()-tick);
  assert.equal(p.used_ai,true);
  assert.ok(p.speed_profile.every(s=>s.speed_kmh>=5&&s.speed_kmh<=50&&s.used_ai&&s.features.length===11));
  const sum=p.speed_profile.reduce((v,s)=>v+(s.end_meters-s.start_meters)*3.6/s.speed_kmh,0);
  assert.ok(Math.abs(sum-p.travel_minutes*60)<1e-6);
  return {name:f.name,route:f.route,at:f.at,expected_profile:p};
});
const names=new Set(read(fixtures+'/eta_simulation_profiles.json').map(f=>f.name));
writeFileSync(fixtures+'/eta_simulation_profiles.json',JSON.stringify(profiles.filter(f=>names.has(f.name))));

// Turn demo without OSM nodes: braking into the corner, recovery after it.
// Stages sit outside the 80 m leg-end zones, which v3 slows on purpose.
const points=[[106.65,10.8],[106.653,10.8],[106.653,10.803]];
const lengths=points.slice(1).map((p,i)=>distance(points[i],p));
const route={distance:lengths.reduce((s,v)=>s+v,0),duration:lengths.reduce((s,v)=>s+v,0)*.072,
  geometry:{coordinates:points},legs:[{annotation:{distance:lengths,duration:lengths.map(v=>v*.072)}}]};
const turn=buildEtaProfile(route,'2026-10-07T12:00:00+07:00',model,{...roadContext,speed_roads:null});
const speedAt=at=>turn.speed_profile.find(s=>at<s.end_meters)?.speed_kmh;
const stages=[['straight',120],['braking',lengths[0]-35],['corner',lengths[0]],['accelerating',lengths[0]+25],
  ['recovered',route.distance-120],['arriving',route.distance-10]].map(([name,at])=>{
  const i=at<lengths[0]?0:1,t=(at-(i?lengths[0]:0))/lengths[i];
  return {name,meters:at,point:points[i].map((v,axis)=>v+(points[i+1][axis]-v)*t),speed_kmh:speedAt(at)};
});
assert.ok(stages[0].speed_kmh>40&&stages[2].speed_kmh<23&&stages[4].speed_kmh>40&&stages[5].speed_kmh<stages[4].speed_kmh/2,
  JSON.stringify(stages));
writeFileSync(fixtures+'/eta_turn_profile.json',JSON.stringify({route,profile:turn,stages}));

timings.sort((a,b)=>a-b);
const report={model_cases:1000,route_cases:profiles.length,maximum_tree_error:maximum,
  warm_p50_ms:timings[Math.floor(timings.length*.5)],warm_p90_ms:timings[Math.floor(timings.length*.9)],
  max_ms:timings.at(-1),turn_stages:stages.map(s=>[s.name,s.speed_kmh]),
  minimum_speed:Math.min(...profiles.flatMap(f=>f.expected_profile.speed_profile.map(s=>s.speed_kmh)))};
writeFileSync(out+'/javascript_verification.json',JSON.stringify(report,null,2));
console.log(JSON.stringify(report));
