"use strict";

const $ = (id) => document.getElementById(id);
const minute = 60000;
const calendar = new Intl.DateTimeFormat("vi-VN", {
  timeZone: "Asia/Ho_Chi_Minh",
  day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit",
});
const stamp = (time) => calendar.format(time);
const metrics = [...$("workMetrics").querySelectorAll("button")];
let snapshot = null, work = null, records = [];
let mapFailed = false, filter = "all", selectedId = null, observedAt = null;
let period = Number($("period").value), now = null;

function element(tag, caption, className) {
  const node = document.createElement(tag);
  if (caption) node.textContent = caption;
  if (className) node.className = className;
  return node;
}

function post(type, id) {
  if (parent !== window) parent.postMessage(
    JSON.stringify({ channel: "gh-twin", type, id }), location.origin);
}

function setWorkRegion(index) {
  region = index;
  cityDetail = false;
  syncMapControls();
  render();
}

function selectWorkCase(id) {
  selectedId = id;
  render();
}

function normalize(value) {
  return value.toLowerCase().normalize("NFD").replace(/\p{M}/gu, "")
    .replaceAll("đ", "d").replace(/[^a-z0-9]/g, "");
}

function renderStatus() {
  const messages = [];
  if (work?.failed) messages.push("Gián đoạn đồng bộ hồ sơ");
  if (work?.at) messages.push("Hồ sơ lúc " + stamp(Date.parse(work.at)));
  if (mapFailed) messages.push(snapshot ? "Vị trí đang dùng bản chụp gần nhất" : "Chưa tải được vị trí");
  $("sync").textContent = messages.join(" · ") || "Đang tải hồ sơ…";
  $("sync").parentElement.classList.toggle("error", mapFailed || Boolean(work?.failed));
}

function renderMetrics(cases) {
  metrics.forEach((button) => {
    const key = button.dataset.filter;
    const total = cases.filter((ticket) => matchesPhase(ticket, key)).length;
    button.setAttribute("aria-pressed", String(key === filter));
    button.querySelector("strong").textContent = work?.at ? total.toLocaleString("vi-VN") : "—";
  });
}

function caseRow(ticket) {
  const item = element("li");
  const source = workPhases[ticket.phase];
  const tone = ticket.phase === "responded" ? "done" : ticket.phase === "late" ? "late" : "wait";
  const button = element("button", "", "work-item tone-" + tone);
  button.type = "button";
  button.dataset.caseId = ticket.id;
  button.setAttribute("aria-pressed", String(ticket.id === selectedId));
  const meta = element("span", "", "work-meta");
  meta.append(element("small", ticket.code || (ticket.orderId ? "Đơn hàng" : "Hỗ trợ chung")),
    element("span", source.label));
  button.append(meta, element("strong", ticket.subject),
    element("small", hasPoint(ticket) ? cities[ticket.zone].name : "Chưa có vị trí"));
  button.onclick = () => selectWorkCase(ticket.id);
  item.append(button);
  return item;
}

function renderCases(cases, at) {
  const list = $("caseList");
  const focused = list.contains(document.activeElement) ? document.activeElement.dataset.caseId : null;
  list.replaceChildren(...cases.map(caseRow));
  if (focused) [...list.querySelectorAll("button")].find((button) =>
    button.dataset.caseId === focused)?.focus({ preventScroll: true });
  $("count").textContent = work?.at ? cases.length.toLocaleString("vi-VN") : "—";
  $("listEmpty").hidden = cases.length > 0;
  $("listEmpty").textContent = work?.at
    ? "Không có hồ sơ khớp bộ lọc tại mốc này."
    : work?.failed ? "Không tải được hồ sơ. Bấm Làm mới để thử lại." : "Đang tải hồ sơ…";
  const selected = cases.find((ticket) => ticket.id === selectedId);
  $("caseFocus").hidden = !selected;
  if (!selected) return;
  $("focusCode").textContent = selected.code ?? "";
  $("focusSubject").textContent = selected.subject;
  $("focusPlace").textContent = hasPoint(selected)
    ? "Điểm lấy hàng · " + cities[selected.zone].name : "Chưa có vị trí điểm lấy hàng";
  $("milestones").replaceChildren(...workMilestones(selected).filter((event) => event.at <= at).map((event) => {
    const row = element("li");
    const time = element("time", stamp(event.at));
    time.dateTime = new Date(event.at).toISOString();
    row.append(time, element("span", event.label));
    return row;
  }));
}

function renderTime(at, start) {
  const slider = $("scrub");
  slider.disabled = now === null;
  $("present").disabled = observedAt === null;
  $("clock").textContent = observedAt === null ? "Hiện tại" : stamp(at);
  if (now === null) return;
  slider.max = String(period);
  slider.step = String(period === 1440 ? 1 : 5);
  slider.value = String(Math.round((at - start) / minute));
  slider.setAttribute("aria-valuetext", stamp(at));
  $("timeStart").textContent = stamp(start);
  $("timeEnd").textContent = stamp(now);
  const bars = Array(24).fill(0);
  const bucket = (now - start) / bars.length;
  for (const ticket of records) {
    if (region >= 0 && ticket.zone !== region) continue;
    for (const { at } of workMilestones(ticket)) {
      if (at >= start && at <= now) bars[Math.min(23, Math.floor((at - start) / bucket))]++;
    }
  }
  const maximum = Math.max(1, ...bars);
  $("activity").replaceChildren(...bars.map((total) => {
    const bar = element("i");
    bar.style.setProperty("--bar-height", (100 * total / maximum) + "%");
    return bar;
  }));
}

function render() {
  const start = now === null ? null : now - period * minute;
  const at = observedAt === null ? now : Math.max(start, Math.min(now, observedAt));
  const cases = at === null ? [] : casesAt(records, at, region);
  const query = normalize($("query").value);
  const visible = cases.filter((ticket) => matchesPhase(ticket, filter) &&
    normalize([ticket.code, ticket.subject].filter(Boolean).join(" ")).includes(query));

  renderStatus();
  renderMetrics(cases);
  renderTime(at, start);
  renderCases(visible, at);
  const located = visible.filter(hasPoint).length;
  const area = region < 0 ? "Toàn quốc" : cities[region].name;
  $("mapSummary").textContent = snapshot
    ? area + " · " + located + " có vị trí · " + (visible.length - located) + " thiếu vị trí"
    : area + (mapFailed ? " · Chưa đồng bộ vị trí" : " · Đang tải vị trí");
  syncWorkMap(visible, selectedId);
}

function syncData() {
  const captured = [Date.parse(snapshot?.at), Date.parse(work?.at)].filter(Number.isFinite);
  now = captured.length ? Math.max(...captured) : null;
  records = joinWorkCases(work?.tickets ?? [], snapshot);
  render();
}

$("workMetrics").addEventListener("click", (event) => {
  const button = event.target.closest("[data-filter]");
  if (!button) return;
  filter = button.dataset.filter === filter ? "all" : button.dataset.filter;
  render();
});
$("query").addEventListener("input", render);
$("period").addEventListener("change", (event) => {
  period = Number(event.target.value);
  render();
});
$("scrub").addEventListener("input", (event) => {
  const offset = period - Number(event.target.value);
  observedAt = offset === 0 ? null : now - offset * minute;
  render();
});
$("present").onclick = () => { observedAt = null; render(); };
$("refresh").onclick = () => post("refresh");
$("openCase").onclick = () => {
  if (selectedId && !$("caseFocus").hidden) post("case", selectedId);
};

window.addEventListener("message", (event) => {
  if (event.origin !== location.origin || event.source !== parent || typeof event.data !== "string") return;
  let message;
  try {
    message = JSON.parse(event.data);
  } catch {
    return;
  }
  if (message?.channel !== "gh-twin") return;
  switch (message.type) {
    case "work":
      work = message.data;
      break;
    case "snapshot":
      snapshot = message.data;
      mapFailed = false;
      break;
    case "denied":
      snapshot = null;
      mapFailed = true;
      break;
    case "error":
      mapFailed = true;
      break;
    default:
      return;
  }
  syncData();
});

installWorkMap();
if (parent === window) $("sync").textContent = "Mở Công việc trong Operations Web để kết nối dữ liệu.";
else post("ready");
