// Synthetic order requests, in minutes relative to 14:00. Negative times model the opening backlog.
const volumeProfiles = [0.84, 0.48, 0.76, 0.43, 1.24, 0.52];
function makeRequests(city, index) {
  let seed = 91 + index * 13;
  function random() {
    seed = (1664525 * seed + 1013904223) >>> 0;
    return seed / 4294967296;
  }
  const records = [];
  for (let at = -24; at <= 30; at++) {
    const peak = 1 + 0.55 * Math.sin((at + index * 2) / 5);
    const rate = city.n * volumeProfiles[index] * peak / 48;
    const count = Math.floor(rate + random());
    for (let i = 0; i < count; i++) {
      const delay = 1 + Math.floor(random() * (index === 4 && at >= 14 ? 24 : 10));
      records.push({at, assigned:at + delay});
    }
  }
  return records;
}
const requestHistory = GEO.cities.map(makeRequests);
const sampleCache = new Map();
function snapshot(city, at) {
  const index = GEO.cities.indexOf(city);
  const key = index * 100 + at;
  if (sampleCache.has(key)) return sampleCache.get(key);
  const active = city.fleet.filter(driver => driver.start <= at);
  const busy = active.filter(driver => driver.busy).length;
  const waiting = requestHistory[index].filter(order => order.at <= at && order.assigned > at);
  const ages = waiting.map(order => at - order.at);
  const sample = {active:active.length, busy, waiting:waiting.length, orders:busy + waiting.length,
    ready:active.length - busy, ages};
  sampleCache.set(key, sample);
  return sample;
}
function bar(values, colors) {
  const total = values.reduce((a,b)=>a+b,0);
  return '<div class="stack" aria-hidden="true">'+values.map((v,i)=>'<i style="width:'+100*v/(total||1)+'%;background:'+colors[i]+'"></i>').join('')+'</div>';
}
function incidentTiming(e, at) {
  const limit = e.city === 2 ? 15 : 10;
  const left = e.when + limit - at;
  return {left, label:left<0?'Quá hạn '+(-left)+' phút':left===0?'Đến hạn ngay':'Còn '+left+' phút'};
}
function renderInsights(cs, s, queue) {
  const samples = cs.map(c=>snapshot(c,minute));
  const ages = samples.flatMap(v=>v.ages).sort((a,b)=>a-b);
  const ready = s.active-s.busy;
  const rate = Math.round(100*s.busy/(s.active||1));
  const over = queue.filter(e=>incidentTiming(e,minute).left<0).length;
  const ageBands = [ages.filter(a=>a<5).length,ages.filter(a=>a>=5&&a<10).length,ages.filter(a=>a>=10).length];
  const teal='#73dbbe', blue='#69a6e2', orange='#ffa76c', gray='#466071';
  function metric(title,num,note,visual) {
    return '<article class="metric"><span>'+title+'</span><strong class="num">'+fmt(num)+'</strong>'+visual+'<small>'+note+'</small></article>';
  }
  $('metrics').innerHTML=[
    metric('Tài xế hoạt động',s.active,fmt(s.busy)+' bận · '+fmt(ready)+' sẵn sàng',bar([s.busy,ready],[teal,gray])),
    metric('Đơn đang xử lý',s.orders,fmt(s.busy)+' có tài xế · '+fmt(s.waiting)+' chờ nhận',bar([s.busy,s.waiting],[blue,orange])),
    metric('Đơn chờ nhận',s.waiting,ageBands[2]+' đơn chờ ≥10 phút',bar(ageBands,[teal,blue,orange])),
    metric('Hồ sơ cần can thiệp',queue.length,over+' quá hạn phản hồi · '+(queue.length-over)+' trong hạn',bar([over,queue.length-over],['#ff867c',orange]))
  ].join('');
  $('analysisScope').textContent=(region<0?'Toàn quốc':cities[region].name)+' · '+hh(minute);
  $('usage').textContent=rate+'%';
  $('oldest').textContent=(ages.at(-1)||0)+' phút';
  $('median').textContent=ages.length?((ages[Math.floor((ages.length-1)/2)]+ages[Math.floor(ages.length/2)])/2).toLocaleString('vi-VN')+' phút':'—';
  $('ageBands').innerHTML=bar(ageBands,[teal,blue,orange])+ageBands.map((v,i)=>'<div class="legendrow"><i style="background:'+ [teal,blue,orange][i]+'"></i>'+['Dưới 5 phút','5–9 phút','Từ 10 phút'][i]+'<b>'+fmt(v)+' đơn</b></div>').join('');
  const orders=cs.flatMap(c=>requestHistory[cities.indexOf(c)]);
  const buckets=Array.from({length:6},(_,i)=>{
    const first=i*5+1, end=Math.min(first+4,minute);
    return {first,end,arrivals:orders.filter(o=>o.at>=first&&o.at<=end).length,assigned:orders.filter(o=>o.assigned>=first&&o.assigned<=end).length};
  });
  const max=Math.max(1,...buckets.flatMap(b=>[b.arrivals,b.assigned]));
  $('flowChart').innerHTML=buckets.map(b=>{
    const future=b.first>minute;
    const col=(v,color)=>'<span class="col" style="height:'+Math.round(v/max*82)+'px;background:'+color+'"><b>'+v+'</b></span>';
    return '<div class="bucket" title="'+(future?'Ngoài khoảng đang xem':hh(b.first)+'–'+hh(b.end)+' · '+b.arrivals+' đơn mới, '+b.assigned+' được nhận')+'"><div class="pair">'+(future?'<small>—</small>':col(b.arrivals,blue)+col(b.assigned,teal))+'</div><time>'+hh(b.first+4)+'</time></div>';
  }).join('');
  const totalIn=buckets.reduce((a,b)=>a+b.arrivals,0),totalOut=buckets.reduce((a,b)=>a+b.assigned,0);
  $('flowSummary').textContent='Từ 14:00 · '+fmt(totalIn)+' đơn mới / '+fmt(totalOut)+' được nhận';
  const ranked=cities.map((c,i)=>({c,i,v:snapshot(c,minute)})).sort((a,b)=>(b.v.waiting-b.v.ready)-(a.v.waiting-a.v.ready));
  const table=$('capacity');
  if(!table.children.length)for(const {c,i} of ranked){
    const tr=document.createElement('tr');tr.dataset.city=i;
    tr.innerHTML='<th><button>'+c.name+'</button></th><td></td><td></td><td></td><td></td>';
    tr.querySelector('button').onclick=()=>selectCity(i);table.appendChild(tr);
  }
  ranked.forEach(({i,v},rank)=>{
    const tr=table.querySelector('[data-city="'+i+'"]'),cells=tr.cells;
    if(table.children[rank]!==tr)table.insertBefore(tr,table.children[rank]);
    tr.classList.toggle('selected',region===i);
    const gap=v.ready-v.waiting;
    cells[1].textContent=fmt(v.ready);cells[2].textContent=fmt(v.waiting);
    cells[3].innerHTML='<span class="'+(gap<0?'orange':'aqua')+'">'+(gap>0?'+':'')+gap+'</span>';
    cells[4].textContent=Math.round(v.busy/(v.active||1)*100)+'%';
  });
}
