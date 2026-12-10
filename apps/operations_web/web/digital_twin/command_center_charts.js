"use strict";

const CC_CARGO_LABELS = {
  food: "Đồ ăn",
  parcel: "Bưu kiện",
  grocery: "Tạp hóa",
  fragile: "Dễ vỡ",
  document: "Tài liệu",
  other: "Khác",
  unclassified: "Chưa phân loại",
};

const CC_RISK_LABELS = {
  contact_issue: "Liên hệ",
  cargo_issue: "Hàng hóa",
  delivery_delay: "Giao trễ",
  suspicious_address: "Địa chỉ",
  repeated_cancellation: "Huỷ lặp lại",
  payment: "Thanh toán",
  safety: "An toàn",
  system: "Hệ thống",
  other: "Khác",
};

const CC_PAYMENT_LABELS = {
  "cod:cash": "COD tiền mặt",
  "prepaid:wallet": "Ví trả trước",
  "prepaid:vnpay": "VNPay",
  "prepaid:payos": "PayOS",
  delivered: "Đã giao",
  in_progress: "Đang thực hiện",
  waiting_pickup: "Chờ nhận",
  cancelled_returned: "Huỷ & Hoàn",
};

const CC_CHART_PALETTE = [
  "#0284c7",
  "#0ea5e9",
  "#16a34a",
  "#d97706",
  "#dc2626",
  "#7c3aed",
  "#64748b",
];

function createCommandCenterCharts() {
  const fmt = (n) => Number(n || 0).toLocaleString("vi-VN");
  const hourlyCanvas = document.getElementById("hourlyChart");
  const hourlyTooltip = document.getElementById("hourlyTooltip");
  let hourlyData = [];
  let hourlyPoints = [];

  function drawSpline(ctx, pts, stroke, fillTop, fillBottom, baseY) {
    if (!pts.length) return;
    if (fillTop) {
      const grad = ctx.createLinearGradient(0, 12, 0, baseY);
      grad.addColorStop(0, fillTop);
      grad.addColorStop(1, fillBottom);
      ctx.beginPath();
      ctx.moveTo(pts[0].x, baseY);
      ctx.lineTo(pts[0].x, pts[0].y);
      for (let i = 0; i < pts.length - 1; i++) {
        const cx = (pts[i].x + pts[i + 1].x) / 2;
        const cy = (pts[i].y + pts[i + 1].y) / 2;
        ctx.quadraticCurveTo(pts[i].x, pts[i].y, cx, cy);
      }
      ctx.lineTo(pts[pts.length - 1].x, pts[pts.length - 1].y);
      ctx.lineTo(pts[pts.length - 1].x, baseY);
      ctx.closePath();
      ctx.fillStyle = grad;
      ctx.fill();
    }

    ctx.beginPath();
    ctx.moveTo(pts[0].x, pts[0].y);
    for (let i = 0; i < pts.length - 1; i++) {
      const cx = (pts[i].x + pts[i + 1].x) / 2;
      const cy = (pts[i].y + pts[i + 1].y) / 2;
      ctx.quadraticCurveTo(pts[i].x, pts[i].y, cx, cy);
    }
    ctx.lineTo(pts[pts.length - 1].x, pts[pts.length - 1].y);
    ctx.strokeStyle = stroke;
    ctx.lineWidth = 2.2;
    ctx.shadowColor = "transparent";
    ctx.shadowBlur = 0;
    ctx.stroke();
  }

  function renderHourly(series) {
    hourlyData = Array.isArray(series) ? series : [];
    const totalActivity = hourlyData.reduce(
      (sum, row) => sum + (row.orders || 0) + (row.human_tickets || 0),
      0,
    );
    const box = document.getElementById("hourlyChartBox");
    const empty = document.getElementById("hourlyEmpty");
    if (!hourlyData.length || totalActivity === 0) {
      box.hidden = true;
      empty.hidden = false;
      hourlyTooltip.hidden = true;
      hourlyPoints = [];
      return;
    }
    box.hidden = false;
    empty.hidden = true;

    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const w = hourlyCanvas.clientWidth || 300;
    const h = hourlyCanvas.clientHeight || 158;
    hourlyCanvas.width = Math.round(w * dpr);
    hourlyCanvas.height = Math.round(h * dpr);
    const ctx = hourlyCanvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    const padL = 30;
    const padR = 10;
    const padT = 14;
    const padB = 22;
    const gw = Math.max(10, w - padL - padR);
    const gh = Math.max(10, h - padT - padB);
    const maxVal = Math.max(
      4,
      ...hourlyData.map((r) => Math.max(r.orders || 0, r.human_tickets || 0)),
    );
    const niceMax = Math.ceil(maxVal / 4) * 4;

    ctx.strokeStyle = "rgba(15, 23, 42, 0.08)";
    ctx.fillStyle = "#64748b";
    ctx.font = '10px "JetBrains Mono", Consolas, monospace';
    ctx.textAlign = "right";
    for (let step = 0; step <= 4; step++) {
      const val = Math.round((niceMax * step) / 4);
      const y = padT + gh - (step / 4) * gh;
      ctx.beginPath();
      ctx.moveTo(padL, y);
      ctx.lineTo(w - padR, y);
      ctx.stroke();
      ctx.fillText(fmt(val), padL - 5, y + 3);
    }

    const orderPts = hourlyData.map((r, i) => ({
      x: padL + (i / Math.max(1, hourlyData.length - 1)) * gw,
      y: padT + gh - ((r.orders || 0) / niceMax) * gh,
      hour: r.hour,
      orders: r.orders || 0,
      tickets: r.human_tickets || 0,
    }));
    const ticketPts = hourlyData.map((r, i) => ({
      x: padL + (i / Math.max(1, hourlyData.length - 1)) * gw,
      y: padT + gh - ((r.human_tickets || 0) / niceMax) * gh,
    }));
    hourlyPoints = orderPts;

    drawSpline(
      ctx,
      orderPts,
      "#0284c7",
      "rgba(2, 132, 199, 0.18)",
      "rgba(2, 132, 199, 0.01)",
      padT + gh,
    );
    drawSpline(
      ctx,
      ticketPts,
      "#d97706",
      "rgba(217, 119, 6, 0.14)",
      "rgba(217, 119, 6, 0.01)",
      padT + gh,
    );

    ctx.textAlign = "center";
    ctx.fillStyle = "#64748b";
    for (const hr of [0, 4, 8, 12, 16, 20, 23]) {
      const pt = orderPts[hr];
      if (pt) ctx.fillText(hr + "h", pt.x, h - 5);
    }
  }

  hourlyCanvas.addEventListener("mousemove", (event) => {
    if (!hourlyPoints.length) return;
    const rect = hourlyCanvas.getBoundingClientRect();
    const mx = event.clientX - rect.left;
    let nearest = hourlyPoints[0];
    let bestDist = Infinity;
    for (const pt of hourlyPoints) {
      const dist = Math.abs(pt.x - mx);
      if (dist < bestDist) {
        bestDist = dist;
        nearest = pt;
      }
    }
    hourlyTooltip.replaceChildren();
    const title = document.createElement("strong");
    title.textContent =
      "Khung " + String(nearest.hour).padStart(2, "0") + ":00–" +
      String(nearest.hour).padStart(2, "0") + ":59 (GMT+7)";
    const line1 = document.createElement("div");
    line1.textContent = "Đơn mới: " + fmt(nearest.orders);
    const line2 = document.createElement("div");
    line2.textContent = "Hồ sơ CSKH: " + fmt(nearest.tickets);
    hourlyTooltip.append(title, line1, line2);
    hourlyTooltip.hidden = false;
    const left = Math.min(rect.width - 175, Math.max(8, nearest.x - 70));
    hourlyTooltip.style.left = left + "px";
    hourlyTooltip.style.top = "6px";
  });

  hourlyCanvas.addEventListener("mouseleave", () => {
    hourlyTooltip.hidden = true;
  });

  function formatDonutLabel(mode, row) {
    if (mode === "risk") {
      const priMap = {
        critical: "Khẩn cấp",
        high: "Ưu tiên cao",
        medium: "Trung bình",
        normal: "Thông thường",
        low: "Thấp",
      };
      return CC_RISK_LABELS[row.key] || priMap[row.key] || row.key || "Khác";
    }
    if (mode === "payment") {
      return CC_PAYMENT_LABELS[row.key] || row.key || "Khác";
    }
    return row.key || "Chưa cập nhật";
  }

  function renderDonut(donuts, mode, options = {}) {
    const titleMap = {
      risk: options.scoped ? "Cơ cấu CSKH / Sự cố" : "Cơ cấu sự cố",
      payment: options.scoped ? "Cơ cấu trạng thái đơn" : "Cơ cấu thanh toán",
      vehicle: "Cơ cấu loại xe",
    };
    const centerMap = {
      risk: "SỰ CỐ",
      payment: "ĐƠN",
      vehicle: "TÀI XẾ",
    };
    const rawList =
      mode === "risk"
        ? donuts?.risk_categories
        : mode === "payment"
          ? donuts?.payments
          : donuts?.vehicles;
    const items = (Array.isArray(rawList) ? rawList : [])
      .filter((row) => (row.count || 0) > 0)
      .map((row, idx) => ({
        label: formatDonutLabel(mode, row),
        count: Number(row.count || 0),
        color: CC_CHART_PALETTE[idx % CC_CHART_PALETTE.length],
      }));

    document.getElementById("donutTitle").textContent = titleMap[mode] || "Cơ cấu";
    const wrap = document.getElementById("donutChartWrap");
    const single = document.getElementById("donutSingleCard");
    const empty = document.getElementById("donutEmpty");

    if (!items.length) {
      wrap.hidden = true;
      single.hidden = true;
      empty.hidden = false;
      return;
    }

    const total = items.reduce((sum, item) => sum + item.count, 0);
    if (items.length === 1) {
      wrap.hidden = true;
      empty.hidden = true;
      single.hidden = false;
      document.getElementById("donutSingleLabel").textContent = items[0].label;
      document.getElementById("donutSingleValue").textContent =
        fmt(items[0].count) + " (100%)";
      document.getElementById("donutSingleNote").textContent =
        mode === "vehicle"
          ? "100% tài xế đã duyệt hiện dùng phương tiện này (chưa có loại xe khác), hiển thị dạng thẻ thay cho donut 1 màu."
          : "Toàn bộ bản ghi trong kỳ thuộc 1 nhóm duy nhất, hiển thị dạng thẻ thay cho donut 1 màu.";
      return;
    }

    empty.hidden = true;
    single.hidden = true;
    wrap.hidden = false;

    const canvas = document.getElementById("donutChart");
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = 126 * dpr;
    canvas.height = 126 * dpr;
    const ctx = canvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, 126, 126);

    let start = -Math.PI / 2;
    for (const item of items) {
      const slice = (item.count / total) * Math.PI * 2;
      ctx.beginPath();
      ctx.arc(63, 63, 48, start, start + Math.max(0.03, slice - 0.04));
      ctx.strokeStyle = item.color;
      ctx.lineWidth = 14;
      ctx.shadowBlur = 0;
      ctx.stroke();
      start += slice;
    }

    document.getElementById("donutCenterLabel").textContent = centerMap[mode] || "TỔNG";
    document.getElementById("donutCenterValue").textContent = fmt(total);

    const legend = document.getElementById("donutLegend");
    legend.replaceChildren(
      ...items.slice(0, 6).map((item) => {
        const li = document.createElement("li");
        const dot = document.createElement("i");
        dot.style.background = item.color;
        const name = document.createElement("span");
        name.textContent = item.label;
        const val = document.createElement("b");
        const pct = Math.round((item.count * 100) / total);
        val.textContent = fmt(item.count) + " (" + pct + "%)";
        li.append(dot, name, val);
        return li;
      }),
    );
  }

  function renderTopCargo(list) {
    const items = (Array.isArray(list) ? list : []).filter(
      (row) => (row.count || 0) > 0,
    );
    const stage = document.getElementById("cargoConeStage");
    const empty = document.getElementById("cargoEmpty");
    if (!items.length) {
      stage.hidden = true;
      empty.hidden = false;
      return;
    }
    empty.hidden = true;
    stage.hidden = false;
    stage.style.gridTemplateColumns =
      "repeat(" + items.length + ", minmax(0, 1fr))";
    const max = Math.max(1, ...items.map((r) => r.count || 0));
    const tones = ["#0284c7", "#16a34a", "#d97706", "#0ea5e9", "#dc2626"];

    stage.replaceChildren(
      ...items.map((row, i) => {
        const col = document.createElement("div");
        col.className = "cc-cone-col";
        col.style.setProperty("--tone", tones[i % tones.length]);
        const val = document.createElement("span");
        val.className = "cc-cone-val";
        val.textContent = fmt(row.count);
        const tip = document.createElement("span");
        tip.className = "cc-cone-tip";
        const spike = document.createElement("div");
        spike.className = "cc-cone-spike";
        spike.style.height = Math.max(12, Math.round((row.count / max) * 84)) + "px";
        const label = document.createElement("span");
        label.className = "cc-cone-label";
        label.textContent = CC_CARGO_LABELS[row.key] || row.key || "Khác";
        label.title = label.textContent + ": " + fmt(row.count) + " đơn";
        col.append(val, tip, spike, label);
        return col;
      }),
    );
  }

  function renderComboPeak(series) {
    const canvas = document.getElementById("comboPeakChart");
    const box = document.getElementById("comboPeakBox");
    const empty = document.getElementById("comboPeakEmpty");
    const meta = document.getElementById("comboPeakMeta");
    if (!canvas || !box || !empty) return;

    const hours = Array.isArray(series) ? series : [];
    const labels = ["00h", "02h", "04h", "06h", "08h", "10h", "12h", "14h", "16h", "18h", "20h", "22h"];
    const bars = new Array(12).fill(0);
    for (const h of hours) {
      const idx = Math.max(0, Math.min(11, Math.floor((h.hour || 0) / 2)));
      bars[idx] += Number(h.orders || 0);
    }
    const total = bars.reduce((s, v) => s + v, 0);
    if (total <= 0) {
      box.hidden = true;
      empty.hidden = false;
      if (meta) meta.textContent = "—";
      return;
    }
    box.hidden = false;
    empty.hidden = true;

    let peakIdx = 0;
    for (let i = 1; i < bars.length; i++) {
      if (bars[i] > bars[peakIdx]) peakIdx = i;
    }
    if (meta) {
      meta.textContent = "Đỉnh " + labels[peakIdx] + ": " + fmt(bars[peakIdx]);
    }

    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const w = canvas.clientWidth || 300;
    const h = canvas.clientHeight || 114;
    canvas.width = Math.round(w * dpr);
    canvas.height = Math.round(h * dpr);
    const ctx = canvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    const padL = 28, padR = 8, padT = 10, padB = 18;
    const gw = Math.max(20, w - padL - padR);
    const gh = Math.max(20, h - padT - padB);
    const peakVal = Math.max(1, ...bars);

    ctx.strokeStyle = "rgba(15, 23, 42, 0.08)";
    ctx.fillStyle = "#64748b";
    ctx.font = '9.5px "JetBrains Mono", Consolas, monospace';
    ctx.textAlign = "right";
    for (let step = 0; step <= 2; step++) {
      const y = padT + gh * (step / 2);
      ctx.beginPath();
      ctx.moveTo(padL, y);
      ctx.lineTo(w - padR, y);
      ctx.stroke();
      ctx.fillText(fmt(Math.round(peakVal * (1 - step / 2))), padL - 4, y + 3);
    }

    const slotW = gw / bars.length;
    const barW = Math.max(6, Math.min(16, slotW * 0.48));
    const pts = [];

    bars.forEach((v, i) => {
      const cx = padL + i * slotW + slotW / 2;
      const bh = (v / peakVal) * (gh - 4);
      const topY = padT + gh - bh;
      pts.push({ x: cx, y: topY });

      if (bh > 1) {
        const isPeak = i === peakIdx;
        const grad = ctx.createLinearGradient(0, topY, 0, padT + gh);
        if (isPeak) {
          grad.addColorStop(0, "rgba(217, 119, 6, 0.92)");
          grad.addColorStop(1, "rgba(217, 119, 6, 0.18)");
        } else {
          grad.addColorStop(0, "rgba(2, 132, 199, 0.85)");
          grad.addColorStop(1, "rgba(2, 132, 199, 0.16)");
        }
        ctx.fillStyle = grad;
        ctx.fillRect(cx - barW / 2, topY, barW, bh);
      }

      if (i % 2 === 0 || i === peakIdx) {
        ctx.textAlign = "center";
        ctx.fillStyle = i === peakIdx ? "#b45309" : "#64748b";
        ctx.fillText(labels[i], cx, h - 4);
      }
    });

    if (pts.length > 1) {
      ctx.beginPath();
      pts.forEach((p, idx) => (idx === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y)));
      ctx.strokeStyle = "#16a34a";
      ctx.lineWidth = 1.9;
      ctx.stroke();
    }
  }

  function renderRadarAndGauges({
    successPct = null,
    onTimePct = null,
    rating = null,
    fleetPct = null,
    slaPct = null,
    scopeLabel = "5 trục SLA",
  } = {}) {
    const scopeEl = document.getElementById("radarScopeMeta");
    if (scopeEl) scopeEl.textContent = scopeLabel;

    const radar = document.getElementById("radarQualityCanvas");
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    if (radar) {
      radar.width = 144 * dpr;
      radar.height = 132 * dpr;
      const ctx = radar.getContext("2d");
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.clearRect(0, 0, 144, 132);

      const cx = 72, cy = 69, R = 42;
      const axes = [
        ["T.Công", Math.max(0.08, Math.min(1, (successPct ?? 0) / 100))],
        ["Đúng hạn", Math.max(0.08, Math.min(1, (onTimePct ?? 0) / 100))],
        ["Sao ★", Math.max(0.08, Math.min(1, (rating ?? 0) / 5))],
        ["Đội xe", Math.max(0.08, Math.min(1, (fleetPct ?? 0) / 100))],
        ["SLA", Math.max(0.08, Math.min(1, (slaPct ?? 100) / 100))],
      ];

      [0.35, 0.68, 1].forEach((lv) => {
        ctx.beginPath();
        axes.forEach((_, i) => {
          const a = -Math.PI / 2 + (i * Math.PI * 2) / 5;
          const x = cx + Math.cos(a) * R * lv;
          const y = cy + Math.sin(a) * R * lv;
          if (i === 0) ctx.moveTo(x, y);
          else ctx.lineTo(x, y);
        });
        ctx.closePath();
        ctx.strokeStyle = "rgba(15, 23, 42, 0.12)";
        ctx.lineWidth = 0.85;
        ctx.stroke();
      });

      axes.forEach(([lb], i) => {
        const a = -Math.PI / 2 + (i * Math.PI * 2) / 5;
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        ctx.lineTo(cx + Math.cos(a) * R, cy + Math.sin(a) * R);
        ctx.strokeStyle = "rgba(15, 23, 42, 0.1)";
        ctx.stroke();

        ctx.fillStyle = "#475569";
        ctx.font = '600 9px "Inter", "Segoe UI", sans-serif';
        ctx.textAlign = "center";
        ctx.fillText(
          lb,
          cx + Math.cos(a) * (R + 15),
          cy + Math.sin(a) * (R + 12) + 3,
        );
      });

      ctx.beginPath();
      axes.forEach(([, v], i) => {
        const a = -Math.PI / 2 + (i * Math.PI * 2) / 5;
        const x = cx + Math.cos(a) * R * v;
        const y = cy + Math.sin(a) * R * v;
        if (i === 0) ctx.moveTo(x, y);
        else ctx.lineTo(x, y);
      });
      ctx.closePath();
      ctx.fillStyle = "rgba(22, 163, 74, 0.18)";
      ctx.strokeStyle = "#16a34a";
      ctx.lineWidth = 1.8;
      ctx.fill();
      ctx.stroke();
    }

    function drawMiniArc(canvasId, valId, pct, color) {
      const c = document.getElementById(canvasId);
      const valEl = document.getElementById(valId);
      if (valEl) {
        valEl.textContent = pct == null ? "—" : pct.toFixed(1).replace(".", ",") + "%";
        valEl.style.color = color;
      }
      if (!c) return;
      c.width = 46 * dpr;
      c.height = 46 * dpr;
      const ctx = c.getContext("2d");
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.clearRect(0, 0, 46, 46);
      const start = Math.PI * 0.75, sweep = Math.PI * 1.5;
      ctx.beginPath();
      ctx.arc(23, 24, 17, start, start + sweep);
      ctx.strokeStyle = "#e2e8f0";
      ctx.lineWidth = 4.6;
      ctx.lineCap = "round";
      ctx.stroke();

      const ratio = pct == null ? 0 : Math.max(0, Math.min(1, pct / 100));
      if (ratio > 0) {
        ctx.beginPath();
        ctx.arc(23, 24, 17, start, start + sweep * ratio);
        ctx.strokeStyle = color;
        ctx.lineWidth = 4.6;
        ctx.lineCap = "round";
        ctx.stroke();
      }
    }

    drawMiniArc("gaugeSlaCanvas", "gaugeSlaVal", onTimePct, "#0284c7");
    drawMiniArc("gaugeFleetCanvas", "gaugeFleetVal", fleetPct, "#16a34a");
  }

  return {
    renderHourly,
    renderComboPeak,
    renderDonut,
    renderRadarAndGauges,
    renderTopCargo,
    cargoLabel: (key) => CC_CARGO_LABELS[key] || key || "Chưa phân loại",
  };
}
