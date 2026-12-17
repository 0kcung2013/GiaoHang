// Stop proximity for the v3 effective-speed model. Positions are geometry meters
// along one leg; a stop slows the approach before it, never the road after it.
export const STOP_ZONES={signal:60,junction:30,endpoint:80};
const MERGE_METERS=30,ROUND=10;
const round=value=>Math.round(value*ROUND)/ROUND;

// A traffic signal outranks a junction at the same place; nearby OSM nodes of
// one intersection count as a single stop at the first node reached.
export function routeStops(lengths,nodes,index) {
  const stops={signal:[],junction:[]};
  if(!Array.isArray(nodes)||nodes.length!==lengths.length+1) return stops;
  let along=0;
  for(let i=0;i<nodes.length;i++) {
    if(i>0) along+=lengths[i-1];
    // The first node is the departure point, handled by the endpoint zone.
    if(i===0) continue;
    const value=index.get(nodes[i]);
    if(value===null||value===undefined) continue;
    const kind=(value>>5)&1?'signal':(value>>4)&1?'junction':null;
    if(!kind) continue;
    const list=stops[kind];
    if(list.length&&along-list.at(-1)<MERGE_METERS) continue;
    list.push(along);
  }
  stops.junction=stops.junction.filter(at=>!stops.signal.some(s=>Math.abs(s-at)<MERGE_METERS));
  return stops;
}

function approach(list,zone,at) {
  let value=0;
  for(const stop of list) {
    const gap=stop-at;
    if(gap>=0&&gap<=zone) value=Math.max(value,1-gap/zone);
  }
  return value;
}

export function stopFeatures(stops,total,at) {
  const end=Math.max(0,1-at/STOP_ZONES.endpoint,1-(total-at)/STOP_ZONES.endpoint);
  return [round(approach(stops.signal,STOP_ZONES.signal,at)),
    round(approach(stops.junction,STOP_ZONES.junction,at)),round(end)];
}

// Cut points inside each approach zone keep proximity piecewise: 10 m for
// signals and leg ends, 15 m for the short junction zone.
export function stopCuts(stops,total,start,length) {
  const values=[0,1],zones=[[0,STOP_ZONES.endpoint,10],[total-STOP_ZONES.endpoint,total,10]];
  for(const at of stops.signal) zones.push([at-STOP_ZONES.signal,at,10]);
  for(const at of stops.junction) zones.push([at-STOP_ZONES.junction,at,15]);
  for(const [from,to,step] of zones) {
    if(to<=start||from>=start+length) continue;
    for(let at=from;at<=to+1e-9;at+=step) if(at>start&&at<start+length) values.push((at-start)/length);
  }
  return values;
}
