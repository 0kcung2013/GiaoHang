"use strict";

const canvas = document.getElementById("map");
const ctx = canvas.getContext("2d");
let width = 0, height = 0, region = -1, cityDetail = false;
let visibleCases = [], selectedCase = null;
let mapTargets = [];

function casePrism(x, y, group) {
  const focus = group.find((ticket) => ticket.id === selectedCase) ?? group[0];
  const active = focus.id === selectedCase;
  const color = workPhases[group[0].phase].color;
  const radius = active ? 12 : group.length > 1 ? 10 : 8;
  const lift = radius + 4;
  const top = y - lift;
  const project = (point) => point;
  circle(x, y, radius + 5, color + "32", active ? color : null);
  line([[x-radius, top], [x, top+5], [x, y], [x-radius, y-5]], project, color + "8f");
  line([[x, top+5], [x+radius, top], [x+radius, y-5], [x, y]], project, color + "b8");
  line([[x-radius, top], [x, top-5], [x+radius, top], [x, top+5]], project, color, "#101d25", .8);
  if (group.length > 1 || active) {
    const title = group.length > 1 ? String(group.length) : focus.code || "Hồ sơ";
    label(title, Math.max(34, Math.min(width - 34, x)), Math.max(16, top - 8), "#edf5f4", 12);
  }
  mapTargets.push({ x, y: y - lift / 2, click: () => {
    if (region < 0) setWorkRegion(focus.zone);
    else selectWorkCase(focus.id);
  } });
}

function drawPins(pins, position) {
  const clusters = new Map();
  for (const ticket of pins) {
    const [x, y] = position(ticket);
    if (x < 0 || x > width || y < 0 || y > height) continue;
    const key = region < 0 ? ticket.zone : Math.round(x / 21) + ":" + Math.round(y / 21);
    if (!clusters.has(key)) clusters.set(key, { x, y, group: [] });
    clusters.get(key).group.push(ticket);
  }
  for (const { x, y, group } of clusters.values()) casePrism(x, y, group);
}

function draw() {
  if (!width || !height) return;
  syncCameraView();
  mapTargets = [];
  ctx.clearRect(0, 0, width, height);
  ctx.fillStyle = "#0a1a24";
  ctx.fillRect(0, 0, width, height);
  $("mapfoot").textContent = "Vietnamese Provinces Database · Natural Earth";
  const pins = visibleCases.filter(hasPoint);
  if (region >= 0 && region < outsideZone) {
    if (cityDetail) drawDetailedRegion(region, pins);
    else drawProvince(region, pins);
    return;
  }
  const scale = Math.max(1, Math.min((height - 65) / 16.2, (width - 44) / 10.6));
  const project = ([lng, lat]) => cameraPoint(
    width / 2 + (lng - 106.9) * scale,
    height / 2 - (lat - 16.1) * scale,
  );
  paintNationalMap(project);
  drawPins(pins, (ticket) => project([ticket.lng, ticket.lat]));
}

function syncWorkMap(records, focused) {
  visibleCases = records;
  selectedCase = focused;
  draw();
}

function installWorkMap() {
  for (const [index, area] of cities.entries()) {
    $("province").add(new Option(area.name, String(index)));
  }
  $("province").addEventListener("change", (event) =>
    setWorkRegion(event.target.value === "" ? -1 : Number(event.target.value)));
  $("urban").addEventListener("click", () => {
    cityDetail = !cityDetail;
    syncMapControls();
    draw();
  });
  canvas.addEventListener("click", (event) => {
    if (ignoreMapClick) return;
    const rect = canvas.getBoundingClientRect();
    const x = event.clientX - rect.left;
    const y = event.clientY - rect.top;
    const target = mapTargets.findLast((pin) => Math.hypot(pin.x - x, pin.y - y) <= 15);
    target?.click();
  });
  new ResizeObserver(() => {
    const bounds = canvas.getBoundingClientRect();
    const density = Math.min(window.devicePixelRatio || 1, 2);
    width = bounds.width;
    height = bounds.height;
    canvas.width = Math.round(width * density);
    canvas.height = Math.round(height * density);
    ctx.setTransform(density, 0, 0, density, 0, 0);
    draw();
  }).observe(canvas.parentElement);
  enableMapCamera(canvas);
}

function syncMapControls() {
  $("province").value = region < 0 ? "" : String(region);
  $("urban").hidden = region < 0 || region >= outsideZone;
  $("urban").setAttribute("aria-pressed", String(cityDetail));
  $("urban").textContent = cityDetail ? "Xem địa giới" : "Bản đồ 3D";
}
