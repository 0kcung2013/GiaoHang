// Mô tả (không phải độ chính xác): so thời gian di chuyển v2 và v3 trên tuyến OSRM thật.
// Usage: node compare_v2_v3_routes.mjs <thư mục chứa runtime v2 lấy từ git HEAD>
import {writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {roadRoute} from '../../supabase/functions/_shared/delivery_eta.mjs';
import * as v3data from '../../supabase/functions/_shared/delivery_eta_sim_data.mjs';
import {EtaCorrectionModel as M3} from '../../supabase/functions/_shared/delivery_eta_sim_model.mjs';
import {buildEtaProfile as p3} from '../../supabase/functions/_shared/delivery_eta_sim_profile.mjs';
const dir=process.argv[2];
const load=f=>import(pathToFileURL(`${dir}/delivery_eta_sim_${f}.mjs`).href);
const [v2data,{EtaCorrectionModel:M2},{buildEtaProfile:p2}]=await Promise.all([load('data'),load('model'),load('profile')]);
const m2=new M2(v2data.modelMetadata),m3=new M3(v3data.modelMetadata);
const W1=[10.8909426410856,106.701318121305];
const cases=[
  ['GH-10670 chặng giao (Kho 1 → điểm giao mẫu)',W1,[10.8867033446086,106.696797467404]],
  ['Tài xế → Kho 1 (khoảng 1 km)',[10.8840,106.6950],W1],
  ['Kho 1 → điểm giao 17 km',W1,[10.8700,106.8030]],
  ['Nội thành Q1 → Q3 (khoảng 3 km)',[10.7769,106.7009],[10.7843,106.6844]],
  ['Q10 → Tân Bình (khoảng 5 km)',[10.7726,106.6676],[10.8015,106.6527]],
];
const hours={off_peak:'2020-12-16T12:00:00+07:00',peak:'2020-12-16T18:00:00+07:00'};
const rows=[];
for(const [name,a,b] of cases){
  await new Promise(r=>setTimeout(r,1100));
  const route=await roadRoute([a[1],a[0]],[b[1],b[0]]);
  for(const [key,at] of Object.entries(hours)){
    const x=p2(route,at,m2,v2data.roadContext),y=p3(route,at,m3,v3data.roadContext);
    rows.push({route:name,hour:key,km:+(route.distance_meters/1000).toFixed(2),osrm_min:+(route.osrm_seconds/60).toFixed(2),
      v2_min:+x.travel_minutes.toFixed(2),v3_min:+y.travel_minutes.toFixed(2),
      v2_kmh:+(route.distance_meters*.06/x.travel_minutes).toFixed(1),v3_kmh:+(route.distance_meters*.06/y.travel_minutes).toFixed(1),
      v2_sections:x.speed_profile.length,v3_sections:y.speed_profile.length,used_ai:y.used_ai});
    console.log(JSON.stringify(rows.at(-1)));
  }
}
writeFileSync('output/eta_simulation/segment_v3/compare_v2_v3_routes.json',JSON.stringify(rows,null,2));
