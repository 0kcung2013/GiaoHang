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
};

const CC_CHART_PALETTE = [
  "#00e5ff",
  "#38bdf8",
  "#10e89b",
  "#f59e0b",
  "#ff4d6a",
  "#a78bfa",
  "#94a3b8",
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
    ctx.lineWidth = 2;
    ctx.shadowColor = stroke;
    ctx.shadowBlur = 8;
    ctx.stroke();
    ctx.shadowBlur = 0;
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

    ctx.strokeStyle = "rgba(0, 212, 255, 0.12)";
    ctx.fillStyle = "#6f94b8";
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
      "#00e5ff",
      "rgba(0, 229, 255, 0.28)",
      "rgba(0, 229, 255, 0.01)",
      padT + gh,
    );
    drawSpline(
      ctx,
      ticketPts,
      "#f59e0b",
      "rgba(245, 158, 11, 0.18)",
      "rgba(245, 158, 11, 0.01)",
      padT + gh,
    );

    ctx.textAlign = "center";
    ctx.fillStyle = "#6f94b8";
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
    if (mode === "risk") return CC_RISK_LABELS[row.key] || row.key || "Khác";
    if (mode === "payment") {
      return CC_PAYMENT_LABELS[row.key] || row.key || "Khác";
    }
    return row.key || "Chưa cập nhật";
  }

  function renderDonut(donuts, mode) {
    const titleMap = {
      risk: "Cơ cấu sự cố",
      payment: "Cơ cấu thanh toán",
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
      ctx.shadowColor = item.color;
      ctx.shadowBlur = 7;
      ctx.stroke();
      ctx.shadowBlur = 0;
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
    const tones = ["#00e5ff", "#10e89b", "#f59e0b", "#38bdf8", "#ff4d6a"];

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

  return {
    renderHourly,
    renderDonut,
    renderTopCargo,
    cargoLabel: (key) => CC_CARGO_LABELS[key] || key || "Chưa phân loại",
  };
}
