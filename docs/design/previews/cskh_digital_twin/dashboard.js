'use strict';
const $ = id => document.getElementById(id);
const canvas = $('map'), ctx = canvas.getContext('2d');
const fmt = n => n.toLocaleString('vi-VN');
const hh = t => '14:' + String(t).padStart(2,'0');
let region = -1, layer = 'drivers', minute = 30, timer = null, chosen = null, selectedDriver = null;
let width = 0, height = 0, targets = [];
const incidents = [
  {city:4,driver:12,code:'GH-24018',when:27,last:17,title:'Mất tín hiệu GPS',note:'Tài xế đã lấy hàng lúc 14:10. Liên hệ tài xế để xác minh vị trí và tình trạng hàng.'},
  {city:0,driver:18,code:'GH-23982',when:22,title:'Khách cần xác minh điểm giao',note:'Đối chiếu địa chỉ trên đơn và nội dung trao đổi với người nhận.'},
  {city:2,driver:6,code:'GH-23961',when:12,title:'Tài xế yêu cầu hỗ trợ',note:'Tài xế đã báo khó tiếp cận điểm giao. Kiểm tra hướng tiếp cận với người nhận.'}
];
const cities = GEO.cities;
for (const [k,c] of cities.entries()) {
  const roads = c.roads.filter(pts => pts.length > 2 && pts.every(([x,y])=>Math.abs(x)<820 && Math.abs(y)<650));
  c.fleet = Array.from({length:c.n},(_,i)=>({
    id:'TX-'+String((k+1)*1000+i), road:roads[(i*157+13)%roads.length],
    start:i%9===8?i%24:0, busy:i%4!==3
  }));
}
function stats(c) {
  const {active,busy,waiting,orders}=snapshot(c,minute);
  return {active,busy,waiting,orders};
}
function position(d,t) {
  const pts=d.road, phase=((Number(d.id.slice(3))%12+t)/46)*(pts.length-1);
  const i=Math.min(pts.length-2,Math.floor(phase)), f=phase-i;
  return [pts[i][0]+(pts[i+1][0]-pts[i][0])*f,pts[i][1]+(pts[i+1][1]-pts[i][1])*f];
}
function selectCity(k){region=k;chosen=null;selectedDriver=null;render()}
function chooseCase(e){region=e.city;chosen=e;selectedDriver=e.driver;render()}
function setTime(v){minute=Number(v);if(chosen && minute<chosen.when){chosen=null;selectedDriver=null}if(region>=0 && selectedDriver!==null && cities[region].fleet[selectedDriver].start>minute)selectedDriver=null;render()}
function halt(){clearInterval(timer);timer=null;$('play').textContent='▶ Phát lại'}
$('play').onclick=()=>{if(timer){halt();return}if(minute===30)setTime(0);$('play').textContent='Ⅱ Tạm dừng';timer=setInterval(()=>{setTime(Math.min(30,minute+1));if(minute===30)halt()},700)};
$('slider').oninput=e=>{halt();setTime(e.target.value)};
$('now').onclick=()=>{halt();setTime(30)};$('back').onclick=()=>selectCity(-1);
for(const id of ['drivers','orders'])$(id).onclick=()=>{layer=id;render()};
function updateRows(el,items,callback) {
  const old=el.contains(document.activeElement)?document.activeElement.dataset.key:null;
  el.replaceChildren(...items.map(({key,html,active})=>{const b=document.createElement('button');b.className='row'+(active?' active':'');b.dataset.key=key;b.innerHTML=html;b.onclick=()=>callback(key);return b}));
  if(old!==null)Array.from(el.children).find(b=>b.dataset.key===old)?.focus({preventScroll:true});
}
function render(){
  const cs=region<0?cities:[cities[region]],s=cs.map(stats).reduce((a,b)=>Object.fromEntries(Object.keys(b).map(k=>[k,a[k]+b[k]])),{active:0,busy:0,orders:0,waiting:0});
  const queue=incidents.filter(e=>e.when<=minute && (region<0||e.city===region));
  queue.sort((a,b)=>incidentTiming(a,minute).left-incidentTiming(b,minute).left);
  renderInsights(cs,s,queue);
  const loc=region<0?'Toàn quốc':cities[region].name;
  $('mapTitle').textContent=region<0?'Bản đồ Việt Nam':loc;
  $('scope').textContent=region<0?'6 khu vực':'Bản đồ đô thị 3D';$('back').hidden=region<0;
  $('stamp').textContent=loc+'  /  '+hh(minute)+' GMT+7';$('clock').textContent=hh(minute);$('slider').value=minute;
  $('drivers').setAttribute('aria-pressed',layer==='drivers');$('orders').setAttribute('aria-pressed',layer==='orders');
  const key=layer==='drivers'?'active':'orders';$('unit').textContent=layer==='drivers'?'Tài xế':'Đơn đang xử lý';
  const ranking=cities.map((c,k)=>({c,k,n:stats(c)[key]})).sort((a,b)=>b.n-a.n);
  updateRows($('regions'),ranking.map(({c,k,n})=>({key:k,active:k===region,html:'<span class="name">'+c.name+'</span><span class="bar"><i style="width:'+n*100/ranking[0].n+'%"></i></span><b class="mono">'+fmt(n)+'</b>'})),selectCity);
  $('caseCount').textContent=queue.length+' hồ sơ';
  updateRows($('cases'),queue.map(e=>({key:e.code,active:chosen===e,html:'<i class="case-dot"></i><span class="name">'+e.title+'<small>'+e.code+' · '+cities[e.city].name+'</small></span><span class="case-sla '+(incidentTiming(e,minute).left<0?'late':'')+'">'+incidentTiming(e,minute).label+'</span>'})),code=>chooseCase(queue.find(e=>e.code===code)));
  if(!queue.length)$('cases').textContent='Chưa có hồ sơ tại mốc này.';
  const d=region>=0 && selectedDriver!==null?cities[region].fleet[selectedDriver]:null;
  $('detail').innerHTML=chosen?'<div class="detail"><b>'+chosen.code+' · '+d.id+'</b><small>'+chosen.note+'</small></div>':d?'<div class="detail"><b>'+d.id+'</b><small>'+(d.busy?'Đang giao hàng':'Sẵn sàng nhận đơn')+' · '+loc+'</small></div>':'';
  $('mapfoot').textContent=region<0?'Địa giới tham chiếu 2020 · geoBoundaries / Natural Earth':(layer==='orders'?'Vị trí đơn đang giao':'Vị trí tài xế')+' · © OpenStreetMap';
  draw();
}
function line(points,project,fill,stroke,lw=1){if(!points.length)return;ctx.beginPath();points.forEach((pt,i)=>{const p=project(pt);i?ctx.lineTo(...p):ctx.moveTo(...p)});if(fill){ctx.closePath();ctx.fillStyle=fill;ctx.fill()}if(stroke){ctx.strokeStyle=stroke;ctx.lineWidth=lw;ctx.stroke()}}
function circle(x,y,r,fill,stroke){ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.fillStyle=fill;ctx.fill();if(stroke){ctx.strokeStyle=stroke;ctx.lineWidth=1;ctx.stroke()}}
function label(s,x,y,color,size=12,align='center'){ctx.font='600 '+size+'px "Segoe UI",Arial';ctx.textAlign=align;ctx.fillStyle=color;ctx.fillText(s,x,y)}
function draw(){
  if(!width||!height)return;
  targets=[];ctx.clearRect(0,0,width,height);ctx.fillStyle='#0a1a24';ctx.fillRect(0,0,width,height);
  if(region<0){
    const scale=Math.min((height-50)/15.9,(width-80)/10);
    const project=([x,y])=>[width*.49+(x-106.35)*scale*.97,height*.5-(y-15.95)*scale];
    for(const r of GEO.near)line(r,project,'#182b32','#324047',.7);
    for(let x=95;x<121;x+=2)line([[x,4],[x,29]],project,null,'#31465160',.7);
    for(let y=4;y<30;y+=2)line([[92,y],[121,y]],project,null,'#31465160',.7);
    for(const r of GEO.land)line(r,project,'#265350','#2b756b',5);
    for(const r of GEO.prov)line(r,project,'#285551','#46726b',.6);
    for(const r of GEO.land)line(r,project,null,'#8bc6ae',1.2);
    for(const [s,x,y] of [['L À O',102.7,19.4],['CAMPUCHIA',103.85,12.4],['BIỂN ĐÔNG',112,15.2],['TRUNG QUỐC',108.3,23.35]])label(s,...project([x,y]),'#69818a',10);
    const offsets=[[-14,-12],[15,15],[16,2],[16,-2],[14,-10],[-12,22]];
    for(const [i,c] of cities.entries()){
      const [x,y]=project([c.lon,c.lat]), [dx,dy]=offsets[i], val=stats(c)[layer==='drivers'?'active':'orders'];
      const a=dx<0?'right':'left',alignX=x+dx,bg=layer==='drivers'?'#83e4cd':'#ffad71';
      circle(x,y,12,bg+'24');circle(x,y,6,'#0f2529',bg);circle(x,y,2.3,bg);
      const txt=c.name+' · '+fmt(val);
      ctx.font='600 12px "Segoe UI",Arial';const w=ctx.measureText(txt).width+10;
      const bx=a==='right'?alignX-w:alignX;ctx.fillStyle='#0a1a23ed';ctx.fillRect(bx, y+dy-13,w,18);
      label(txt,a==='right'?alignX-5:alignX+5,y+dy,bg,12,a);
      targets.push({x,y,r:14,box:[bx,y+dy-13,w,18],click:()=>selectCity(i)});
    }
  }else drawCity();
}
function drawCity(){
  const c=cities[region],scale=Math.min(width/1450,height/880);
  const project=([x,y])=>[width/2+x*scale,height/2+y*scale*.78];
  for(const w of c.water)line(w,project,'#10374a',null);
  for(const r of c.roads)line(r,project,null,'#33454c',1);
  for(const [h,p] of c.buildings){
    const lift=Math.min(32,Math.max(2,h*.38))*scale;
    line(p,project,'#263c48',null);
    const roof=([x,y])=>{const pt=project([x,y]);return [pt[0]-lift*.25,pt[1]-lift]};
    line(p,roof,'#36525f','#416170',.4);
  }
  const selected=selectedDriver!==null?c.fleet[selectedDriver]:null;
  if(selected){const t=chosen?.last??minute;line(selected.road,project,null,'#a16e4e',2);
    line(Array.from({length:Math.floor(t-selected.start)+1},(_,j)=>position(selected,selected.start+j)),project,null,'#ff9c5b',3)}
  c.fleet.forEach((d,i)=>{
    if(d.start>minute || (layer==='orders'&&!d.busy))return;
    const ev=incidents.find(e=>e.city===region&&e.driver===i&&e.last!==undefined&&minute>=e.last);
    const [x,y]=project(position(d,ev?ev.last:minute));
    const color=ev?'#ff9b61':d.busy?'#76dec9':'#8ea8b6';
    circle(x,y,i===selectedDriver?6:2.6,color);
    targets.push({x,y,r:9,click:()=>{selectedDriver=i;chosen=incidents.find(e=>e.city===region&&e.driver===i&&e.when<=minute)||null;render()}});
  });
  if(selected){const frozen=incidents.find(e=>e.city===region&&e.driver===selectedDriver&&e.last<=minute);
    const [x,y]=project(position(selected,frozen?frozen.last:minute));
    circle(x,y,12,'#ffab5630','#ffac77');const txt=selected.id+(frozen?' · GPS '+hh(frozen.last):'');
    ctx.font='600 12px "Segoe UI",Arial';const w=ctx.measureText(txt).width+18,bx=Math.max(4,Math.min(width-w-4,x-w/2));ctx.fillStyle='#251c17';ctx.fillRect(bx,y-37,w,23);label(txt,bx+w/2,y-21,'#ffbf89');
  }
}
function hit(e){const r=canvas.getBoundingClientRect(),x=e.clientX-r.left,y=e.clientY-r.top;return targets.find(t=>t.box&&x>=t.box[0]&&x<=t.box[0]+t.box[2]&&y>=t.box[1]&&y<=t.box[1]+t.box[3])||targets.reduce((best,t)=>{const d=Math.hypot(t.x-x,t.y-y);return d<=t.r&&(!best||d<best.d)?{...t,d}:best},null)}
canvas.onclick=e=>hit(e)?.click();canvas.onpointermove=e=>{canvas.style.cursor=hit(e)?'pointer':'default'};
new ResizeObserver(()=>{const r=canvas.getBoundingClientRect(),ratio=Math.min(devicePixelRatio||1,2);width=r.width;height=r.height;canvas.width=Math.round(width*ratio);canvas.height=Math.round(height*ratio);ctx.setTransform(ratio,0,0,ratio,0,0);draw()}).observe(canvas.parentElement);
render();
