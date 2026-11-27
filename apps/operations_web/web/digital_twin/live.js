"use strict";
const $ = (id) => document.getElementById(id);
const fmt = (n) => n.toLocaleString("vi-VN");
const formatter = new Intl.DateTimeFormat("vi-VN", {
  hour: "2-digit",
  minute: "2-digit",
  timeZone: "Asia/Ho_Chi_Minh",
});
const time = (ms) => formatter.format(ms);
const journeyLookup = createJourneyLookup({
  openJourney: (id) => send("journey", id),
  formatTime: time,
});
let cityDetail = false,
  nationalProject = null;
const canvas = $("map"),
  ctx = canvas.getContext("2d");
let snapshot = null,
  now = 0,
  region = -1,
  layer = "drivers",
  selected = null;
let width = 0,
  height = 0,
  targets = [],
  groups = [];
// Older snapshots only included busy drivers and ready drivers.
function driverReady(driver) {
  return driver.ready ?? !driver.busy;
}
function fleetStatus(driver) {
  if (driver.busy) return "Đang giữ đơn";
  if (driverReady(driver)) return "Sẵn sàng";
  const captured = Date.parse(driver.gps_at);
  if (!hasPoint(driver) || !Number.isFinite(captured)) return "Online · chưa có GPS";
  if (now - captured > 180000) return "Online · GPS cũ";
  return "Online · chưa sẵn sàng";
}
function summarize(fleet, orders) {
  const busy = fleet.filter((d) => d.busy).length;
  return {
    active: fleet.length,
    busy,
    ready: fleet.filter(driverReady).length,
    orders: orders.length,
    waiting: orders.filter((o) => o.waiting).length,
  };
}
function stats(i) {
  return groups[i].stats;
}
function send(type, id) {
  if (parent !== window)
    parent.postMessage(
      JSON.stringify({ channel: "gh-twin", type, id }),
      location.origin,
    );
}
function status(message, error = false) {
  $("sync").textContent = message;
  $("sync").parentElement.classList.toggle("error", error);
}
function selectCity(i) {
  cityDetail = false;
  region = i;
  selected = null;
  render();
}
function selectMapRecord(record) {
  selected = record.id;
  render({ kind: layer, record });
}
function make(tag, text) {
  const el = document.createElement(tag);
  el.textContent = text;
  return el;
}
function render(fromMap = null) {
  if (!snapshot) return;
  const data = region < 0 ? snapshot : groups[region],
    s = summarize(data.fleet, data.orders);
  renderInsights(s, data.flow);
  const loc = region < 0 ? "Toàn quốc" : cities[region].name;
  $("stamp").textContent = loc + " / " + time(now) + " GMT+7";
  $("mapTitle").textContent = region < 0 ? "Bản đồ Việt Nam" : loc;
  $("scope").textContent =
    region < 0
      ? "Toàn quốc"
      : region < outsideZone
        ? cityDetail
          ? "Bản đồ chi tiết"
          : "Địa giới cấp tỉnh"
        : "Theo tọa độ hiện có";
  $("urban").hidden = region < 0 || region >= outsideZone;
  $("urban").textContent = cityDetail ? "Xem địa giới" : "Bản đồ 3D";
  $("province").value =
    region >= 0 && region < outsideZone ? String(region) : "";
  $("back").hidden = region < 0;
  const drivers = layer === "drivers";
  $("drivers").setAttribute("aria-pressed", drivers);
  $("orders").setAttribute("aria-pressed", !drivers);
  $("unit").textContent = drivers ? "Tài xế" : "Đơn đang xử lý";
  const key = drivers ? "active" : "orders";
  const rank = cities
    .map((c, i) => ({ c, i, n: stats(i)[key] }))
    .sort((a, b) => b.n - a.n);
  $("regions").replaceChildren(
    ...rank
      .filter(
        (v) =>
          v.i < 6 ||
          groups[v.i].fleet.length ||
          groups[v.i].orders.length ||
          region === v.i,
      )
      .map(({ c, i, n }) => {
        const b = make("button", "");
        b.className = "row" + (i === region ? " active" : "");
        b.onclick = () => selectCity(i);
        const name = make("span", c.name);
        name.className = "name";
        const bar = make("span", "");
        bar.className = "bar";
        const fill = make("i", "");
        fill.style.width = (n * 100) / (rank[0].n || 1) + "%";
        bar.append(fill);
        b.append(name, bar, make("b", fmt(n)));
        return b;
      }),
  );
  const detail = $("detail");
  detail.replaceChildren();
  const driver = drivers ? data.fleet.find((d) => d.id === selected) : null;
  if (driver) {
    const panel = make("div", "");
    panel.className = "detail";
    panel.append(
      make("b", "Tài xế " + driver.id.slice(0, 8)),
      make(
        "small",
        fleetStatus(driver) +
          " · GPS cuối " +
          (driver.gps_at ? time(Date.parse(driver.gps_at)) : "chưa ghi nhận"),
      ),
      make(
        "small",
        hasPoint(driver)
          ? driver.lat.toFixed(5) + ", " + driver.lng.toFixed(5)
          : "Chưa có tọa độ",
      ),
    );
    detail.append(panel);
  }
  journeyLookup.update(data.orders, {
    region: loc,
    selectedOrder: drivers ? null : selected,
    fromMap,
  });
  $("mapfoot").textContent =
    region >= 0 && region < outsideZone
      ? cityDetail
        ? "Trung tâm · © OpenStreetMap"
        : "Địa giới cấp tỉnh · Vietnamese Provinces Database"
      : "Vietnamese Provinces Database · Natural Earth";
  draw();
}
function drawCity() {
  const c = cities[region],
    g = groups[region],
    pins = (layer === "drivers" ? g.fleet : g.orders).filter(hasPoint);
  if (region === unknownZone) {
    label("Chưa có tọa độ để hiển thị", width / 2, height / 2, "#a7b8c1");
    return;
  }
  if (region < outsideZone) {
    if (cityDetail) drawDetailedRegion(region, pins);
    else drawProvince(region, pins);
    return;
  }
  const origin = pins[0] || { lat: 16, lng: 106 };
  const merc = (lat) =>
    Math.asinh(Math.tan((Math.max(-85, Math.min(85, lat)) * Math.PI) / 180));
  const xy = (p) => [
    ((p.lng - origin.lng) * 16384000) / 360,
    ((merc(origin.lat) - merc(p.lat)) * 16384000) / (2 * Math.PI),
  ];
  let spanX = 750,
    spanY = 520;
  for (const p of pins) {
    const [x, y] = xy(p);
    spanX = Math.max(spanX, Math.abs(x) * 1.12);
    spanY = Math.max(spanY, Math.abs(y) * 1.12);
  }
  const scale = Math.min(width / (2 * spanX), height / (1.56 * spanY));
  const project = ([x, y]) =>
    cameraPoint(width / 2 + x * scale, height / 2 + y * scale * 0.78);
  const geoProject = ([lng, lat]) => project(xy({ lng, lat }));
  for (const r of GEO.near) line(r, geoProject, "#182b32", "#324047", 0.7);
  for (const p of provinces)
    paintProvince(p, geoProject, "#285551", "#46726b", 0.6);
  drawPins(pins, (p) => project(xy(p)));
}
function drawPins(pins, position) {
  for (const p of pins) {
    const [x, y] = position(p);
    const isDriver = layer === "drivers";
    const stale =
      isDriver && (!p.gps_at || now - Date.parse(p.gps_at) > 180000);
    const color = stale ? "#ffa76c" : isDriver ? "#73dbbe" : "#78acf2";
    circle(x, y, selected === p.id ? 7 : 4, color);
    const click = () => selectMapRecord(p);
    targets.push({ x, y, r: 12, click });
    if (selected === p.id) {
      const title = isDriver
        ? "Tài xế · GPS " + (p.gps_at ? time(Date.parse(p.gps_at)) : "—")
        : p.code || "Đơn hàng";
      label(
        title,
        Math.max(75, Math.min(width - 75, x)),
        Math.max(22, y - 14),
        "#fff",
      );
    }
  }
  if (!pins.length)
    label(
      "Chưa có vị trí trong lớp đang chọn",
      width / 2,
      height - 37,
      "#bbcbd0",
    );
}
canvas.onclick = (e) => {
  if (ignoreMapClick) return;
  const r = canvas.getBoundingClientRect(),
    x = e.clientX - r.left,
    y = e.clientY - r.top;
  const t =
    targets.find(
      (t) =>
        t.box &&
        x >= t.box[0] &&
        x <= t.box[0] + t.box[2] &&
        y >= t.box[1] &&
        y <= t.box[1] + t.box[3],
    ) || targets.find((t) => Math.hypot(t.x - x, t.y - y) < t.r);
  if (t) return t.click();
  if (region < 0 && nationalProject) {
    const [lng, lat] = nationalProject(x, y);
    const i = provinceAt(lng, lat);
    if (i >= 0) selectCity(i);
  }
};
for (const [i, p] of provinces.entries())
  $("province").add(new Option(cities[i].name, i));
$("province").onchange = (e) =>
  selectCity(e.target.value === "" ? -1 : Number(e.target.value));
$("urban").onclick = () => {
  cityDetail = !cityDetail;
  render();
};
$("back").onclick = () => selectCity(-1);
for (const id of ["drivers", "orders"])
  $(id).onclick = () => {
    layer = id;
    selected = null;
    render();
  };
$("archives").onclick = () => send("archives");
$("refresh").onclick = () => send("refresh");
window.addEventListener("message", (event) => {
  if (
    event.origin !== location.origin ||
    event.source !== parent ||
    typeof event.data !== "string"
  )
    return;
  let msg;
  try {
    msg = JSON.parse(event.data);
  } catch {
    return;
  }
  if (msg?.channel !== "gh-twin") return;
  if (msg.type === "denied") {
    snapshot = null;
    groups = [];
    $("loaded").hidden = true;
    $("metrics").replaceChildren();
    status("Tài khoản không có quyền xem dashboard.", true);
    return;
  }
  if (msg.type === "error") {
    status(
      snapshot
        ? "Mất đồng bộ · dữ liệu cuối lúc " + time(now)
        : "Không tải được dashboard. Bấm Làm mới để thử lại.",
      true,
    );
    return;
  }
  if (msg.type !== "snapshot") return;
  snapshot = msg.data;
  now = Date.parse(snapshot.at);
  groups = cities.map(() => ({ fleet: [], orders: [], flow: [] }));
  for (const k of ["fleet", "orders", "flow"])
    for (const row of snapshot[k]) {
      row.zone = zone(row);
      groups[row.zone][k].push(row);
    }
  groups.forEach((g) => (g.stats = summarize(g.fleet, g.orders)));
  status("Đã đồng bộ lúc " + time(now) + " · cập nhật mỗi 30 giây");
  $("loaded").hidden = false;
  render();
});
new ResizeObserver(() => {
  const r = canvas.getBoundingClientRect(),
    d = Math.min(devicePixelRatio || 1, 2);
  width = r.width;
  height = r.height;
  canvas.width = Math.round(width * d);
  canvas.height = Math.round(height * d);
  ctx.setTransform(d, 0, 0, d, 0, 0);
  draw();
}).observe(canvas.parentElement);
if (parent === window)
  status("Mở tab Giám sát trong Operations Web để kết nối dữ liệu.");
else send("ready");
enableMapCamera(canvas);
