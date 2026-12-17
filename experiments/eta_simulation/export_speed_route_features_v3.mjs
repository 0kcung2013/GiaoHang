// v3: extract segment features with the exact runtime builder (OSM nodes, turns,
// stop proximity). Clock features are filled in later by the trainer, because the
// section layout of one route does not depend on the time of day.
// Usage: node export_speed_route_features_v3.mjs <output dir>
import {readFileSync,writeFileSync} from 'node:fs';
import {buildSegmentSpeeds} from './runtime/segment_speeds.mjs';

const out=process.argv[2]??'output/eta_simulation/segment_v3';
const read=p=>JSON.parse(readFileSync(p,'utf8'));
const context=read('packages/giaohang_mobile/assets/ml/eta_simulation_context.json');
const routes=read('output/eta_simulation/routes.json');
const reserved=new Set(read(out+'/reserved_ids.json'));
const stub={metadata:{target:'segment_speed_kmh',minimum_speed_kmh:5,maximum_speed_kmh:50},predict:()=>30};
const PER_ROUTE=90;

function random(seed) {
  return () => {
    seed=(seed+0x6D2B79F5)|0;
    let t=Math.imul(seed^(seed>>>15),1|seed);
    t=(t+Math.imul(t^(t>>>7),61|t))^t;
    return ((t^(t>>>14))>>>0)/4294967296;
  };
}
const next=random(20261218);
const pack=sections=>sections.map(s=>({features:s.features,meters:s.end_meters-s.start_meters}));

const training=[],held=[];
for(const record of routes) {
  const start=record.route.geometry.coordinates[0];
  if(reserved.has(record.route_id)) {
    for(const hour of [7.75,12,17.5]) {
      const at=hour===7.75?'2026-10-07T07:45:00+07:00':hour===12?'2026-10-07T12:00:00+07:00':'2026-10-07T17:30:00+07:00';
      held.push({route_id:record.route_id,hour,sections:pack(buildSegmentSpeeds(record.route,context,at,stub))});
    }
    continue;
  }
  const sections=pack(buildSegmentSpeeds(record.route,context,'2026-10-07T12:00:00+07:00',stub));
  // Partial Fisher-Yates: a seeded sample of sections, kept in route order.
  const order=sections.map((_,i)=>i);
  const take=Math.min(PER_ROUTE,order.length);
  for(let i=0;i<take;i++) {
    const j=i+Math.floor(next()*(order.length-i));
    [order[i],order[j]]=[order[j],order[i]];
  }
  training.push({route_id:record.route_id,start,distance:record.route.distance,
    sections:order.slice(0,take).sort((a,b)=>a-b).map(i=>sections[i])});
}
writeFileSync(out+'/route_sections.json',JSON.stringify(training));
writeFileSync(out+'/held_out_route_features.json',JSON.stringify(held));
console.log(JSON.stringify({training_routes:training.length,training_sections:training.reduce((n,r)=>n+r.sections.length,0),
  held_cases:held.length,held_sections:held.reduce((n,c)=>n+c.sections.length,0)}));
