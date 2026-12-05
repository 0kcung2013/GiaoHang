"use strict";

// Ánh xạ chính xác 34 mã tỉnh/thành trong provinces.js sang 3 vùng miền.
const CC_MACRO_REGIONS = {
  north: new Set([
    "01", "04", "08", "11", "12", "14", "15", "19",
    "20", "22", "24", "25", "31", "33", "37",
  ]),
  central: new Set([
    "38", "40", "42", "44", "46", "48", "51", "52",
    "56", "66", "68",
  ]),
  south: new Set(["75", "79", "80", "82", "86", "91", "92", "96"]),
};

const CC_REGION_LABELS = [
  ["TRUNG QUỐC", 107.6, 23.15],
  ["L À O", 102.7, 19.35],
  ["CAMPUCHIA", 104.35, 12.6],
  ["BIỂN ĐÔNG", 112.15, 14.9],
  ["QĐ. Hoàng Sa", 111.95, 16.55],
  ["QĐ. Trường Sa", 114.2, 10.1],
];

function createCommandCenterMap(callbacks) {
  const fmt = (n) => Number(n || 0).toLocaleString("vi-VN");
  const canvas = document.getElementById("vietnamMap");
  const tooltip = document.getElementById("mapTooltip");
  const attribution = document.getElementById("mapAttribution");
  const ctx = canvas.getContext("2d");

  const VIETNAM_BOUNDS = [101.9, 8.2, 114.8, 23.6];
  const MAINLAND_BOUNDS = [102.0, 8.3, 110.2, 23.5];

  let width = 0;
  let height = 0;
  let macro = "all";
  let layer = "orders";
  let streetBasemap = false;
  let selectedZone = -1;
  let hoveredZone = -1;
  let zoom = 1;
  let panX = 0;
  let panY = 0;
  let viewBounds = null;
  let drag = null;
  let moved = false;
  let frameId = 0;

  let provinceCounts = new Array(provinces.length).fill(0);
  let provinceTicketCounts = new Array(provinces.length).fill(0);
  let provinceDriverCounts = new Array(provinces.length).fill(0);
  let quantiles = [0, 0, 0, 0];
  let mapOrders = [];
  let mapDrivers = [];
  let mapTickets = [];
  let pinTargets = [];
  let currentProject = null;
  let currentUnproject = null;
  let currentBaseScale = 1;
  let vietnamBaseScale = 1;

  const tileLayer =
    typeof createCommandCenterTileLayer === "function"
      ? createCommandCenterTileLayer(() => {
          if (streetBasemap) scheduleDraw();
        })
      : null;

  // Tính sẵn vị trí nhãn trên đa giác đất liền lớn nhất của từng tỉnh/thành.
  const provinceAnchors = provinces.map((p, idx) => {
    let bestBox = [106, 16, 106, 16];
    let bestArea = -1;
    let totalW = Infinity, totalS = Infinity, totalE = -Infinity, totalN = -Infinity;
    for (const poly of p.polys) {
      const box = bounds(poly[0]);
      const area = (box[2] - box[0]) * (box[3] - box[1]);
      if (area > bestArea) {
        bestArea = area;
        bestBox = box;
      }
      if (box[0] < totalW) totalW = box[0];
      if (box[1] < totalS) totalS = box[1];
      if (box[2] > totalE) totalE = box[2];
      if (box[3] > totalN) totalN = box[3];
    }
    const cityGeo = idx < GEO.cities.length ? GEO.cities[idx] : null;
    return {
      lng: cityGeo ? cityGeo.lon : (bestBox[0] + bestBox[2]) / 2,
      lat: cityGeo ? cityGeo.lat : (bestBox[1] + bestBox[3]) / 2,
      box: bestBox,
      totalBox: [totalW, totalS, totalE, totalN],
      isMajorCity: idx < urbanCodes.length,
    };
  });

  function macroOfCode(code) {
    if (CC_MACRO_REGIONS.north.has(code)) return "north";
    if (CC_MACRO_REGIONS.central.has(code)) return "central";
    return "south";
  }

  function scheduleDraw() {
    if (!frameId) {
      frameId = requestAnimationFrame(() => {
        frameId = 0;
        draw();
      });
    }
  }

  function worldBounds([w, s, e, n]) {
    const [wx0, wy0] = ccWorldPoint([w, n]);
    const [wx1, wy1] = ccWorldPoint([e, s]);
    return [wx0, wy0, wx1, wy1];
  }

  function scaleForBounds(geoBounds) {
    if (!width || !height) return 1;
    const [wx0, wy0, wx1, wy1] = worldBounds(geoBounds);
    const spanW = Math.max(1e-5, wx1 - wx0);
    const spanH = Math.max(1e-5, wy1 - wy0);
    return Math.min((width - 48) / spanW, (height - 48) / spanH);
  }

  function provinceBounds(indices) {
    let w = Infinity, s = Infinity, e = -Infinity, n = -Infinity;
    for (const idx of indices) {
      const anchor = provinceAnchors[idx];
      if (!anchor) continue;
      const [pw, ps, pe, pn] = anchor.totalBox;
      if (pw < w) w = pw;
      if (ps < s) s = ps;
      if (pe > e) e = pe;
      if (pn > n) n = pn;
    }
    if (!Number.isFinite(w)) return MAINLAND_BOUNDS;
    return [w, s, e, n];
  }

  function defaultBounds() {
    if (selectedZone >= 0 && selectedZone < outsideZone) {
      return provinceBounds([selectedZone]);
    }
    if (macro === "all") return MAINLAND_BOUNDS;
    const matching = [];
    for (let i = 0; i < provinces.length; i++) {
      if (macroOfCode(provinces[i].code) === macro) matching.push(i);
    }
    return provinceBounds(matching);
  }

  function computeQuantiles(counts) {
    const nonZero = counts.filter((v) => v > 0).sort((a, b) => a - b);
    if (!nonZero.length) return [0, 0, 0, 0];
    const at = (q) => nonZero[Math.min(nonZero.length - 1, Math.floor(q * (nonZero.length - 1)))];
    return [at(0.25), at(0.5), at(0.75), nonZero[nonZero.length - 1]];
  }

  function colorForCount(v, translucent) {
    if (!v || v <= 0) return translucent ? "rgba(10, 34, 68, 0.24)" : "#0a2244";
    const [q1, q2, q3] = quantiles;
    if (v >= q3 && q3 > 0) return translucent ? "rgba(27, 164, 207, 0.36)" : "#1ba4cf";
    if (v >= q2 && q2 > 0) return translucent ? "rgba(18, 128, 173, 0.32)" : "#1280ad";
    if (v >= q1 && q1 > 0) return translucent ? "rgba(15, 95, 140, 0.28)" : "#0f5f8c";
    return translucent ? "rgba(13, 61, 104, 0.26)" : "#0d3d68";
  }

  function updateLegend() {
    const [q1, q2, q3, q4] = quantiles;
    const rows = [
      document.getElementById("legendT1"),
      document.getElementById("legendT2"),
      document.getElementById("legendT3"),
      document.getElementById("legendT4"),
    ];
    document.getElementById("legendT0").textContent = "0";
    if (q4 <= 0) {
      rows[0].textContent = "Chưa có dữ liệu";
      rows[0].parentElement.hidden = false;
      for (let i = 1; i < rows.length; i++) {
        rows[i].textContent = "—";
        rows[i].parentElement.hidden = true;
      }
      return;
    }

    const counts = activeCounts().filter((v) => v > 0);
    const minNonZero = Math.min(...counts);
    if (minNonZero === q4) {
      rows[0].parentElement.hidden = true;
      rows[1].parentElement.hidden = true;
      rows[2].parentElement.hidden = true;
      rows[3].textContent = fmt(q4);
      rows[3].parentElement.hidden = false;
      return;
    }

    const labels = [
      "1 – " + fmt(Math.max(1, q1)),
      fmt(Math.min(q4, q1 + 1)) + " – " + fmt(Math.max(q1, q2)),
      fmt(Math.min(q4, q2 + 1)) + " – " + fmt(Math.max(q2, q3)),
      fmt(Math.min(q4, q3 + 1)) + " – " + fmt(q4) + "+",
    ];
    let prev = "";
    rows.forEach((el, idx) => {
      const text = labels[idx];
      el.textContent = text;
      el.parentElement.hidden = text === prev;
      prev = text;
    });
  }

  function updateAttribution(tileStatus) {
    if (!attribution) return;
    if (!streetBasemap) {
      attribution.textContent =
        "Địa giới 34 tỉnh/thành · Vietnamese Provinces Database · Natural Earth";
      return;
    }
    const suffix = tileStatus?.failed
      ? " · Thiếu nền đường"
      : tileStatus?.pending
        ? " · Đang tải nền đường"
        : "";
    attribution.textContent =
      "Địa giới 34 tỉnh/thành · © OpenStreetMap · OpenFreeMap" + suffix;
  }

  function setData({ orders, drivers, tickets }) {
    mapOrders = orders || [];
    mapDrivers = drivers || [];
    mapTickets = tickets || [];
    provinceCounts = new Array(provinces.length).fill(0);
    provinceTicketCounts = new Array(provinces.length).fill(0);
    provinceDriverCounts = new Array(provinces.length).fill(0);

    for (const o of mapOrders) {
      if (o.zone >= 0 && o.zone < outsideZone) provinceCounts[o.zone]++;
    }
    for (const t of mapTickets) {
      if (t.zone >= 0 && t.zone < outsideZone) provinceTicketCounts[t.zone]++;
    }
    for (const d of mapDrivers) {
      if (d.zone >= 0 && d.zone < outsideZone) provinceDriverCounts[d.zone]++;
    }

    quantiles = computeQuantiles(activeCounts());
    updateLegend();
    draw();
  }

  function activeCounts() {
    if (layer === "drivers") return provinceDriverCounts;
    if (layer === "tickets") return provinceTicketCounts;
    return provinceCounts;
  }

  function setMacro(nextMacro, options = {}) {
    macro = nextMacro || "all";
    if (!options.preserveCamera) {
      selectedZone = -1;
      viewBounds = null;
      zoom = 1;
      panX = 0;
      panY = 0;
    }
    draw();
  }

  function setLayer(nextLayer) {
    layer = nextLayer || "orders";
    quantiles = computeQuantiles(activeCounts());
    updateLegend();
    draw();
  }

  function setStreetBasemap(enabled) {
    streetBasemap = Boolean(enabled);
    draw();
  }

  function setSelectedZone(zoneIndex, options = {}) {
    const changed = zoneIndex !== selectedZone;
    selectedZone = zoneIndex;
    if ((changed && !options.preserveCamera) || options.forceReset) {
      viewBounds = null;
      zoom = 1;
      panX = 0;
      panY = 0;
    }
    draw();
  }

  function zoomToPoints(items) {
    const pts = (items || []).filter(hasPoint);
    if (!pts.length) return false;
    let w = Infinity, s = Infinity, e = -Infinity, n = -Infinity;
    for (const p of pts) {
      if (p.lng < w) w = p.lng;
      if (p.lat < s) s = p.lat;
      if (p.lng > e) e = p.lng;
      if (p.lat > n) n = p.lat;
    }
    const padLng = Math.max(0.03, (e - w) * 0.65);
    const padLat = Math.max(0.03, (n - s) * 0.65);
    viewBounds = [w - padLng, s - padLat, e + padLng, n + padLat];
    zoom = 1;
    panX = 0;
    panY = 0;
    draw();
    return true;
  }

  function zoomToDataRegion() {
    const active =
      layer === "drivers" ? mapDrivers : layer === "tickets" ? mapTickets : mapOrders;
    const pts = (active.length ? active : mapOrders).filter(hasPoint);
    if (!pts.length) {
      resetView();
      return false;
    }
    let w = Infinity, s = Infinity, e = -Infinity, n = -Infinity;
    for (const p of pts) {
      if (p.lng < w) w = p.lng;
      if (p.lat < s) s = p.lat;
      if (p.lng > e) e = p.lng;
      if (p.lat > n) n = p.lat;
    }
    const padLng = Math.max(0.45, (e - w) * 0.45);
    const padLat = Math.max(0.45, (n - s) * 0.45);
    viewBounds = [w - padLng, s - padLat, e + padLng, n + padLat];
    zoom = 1;
    panX = 0;
    panY = 0;
    draw();
    return true;
  }

  function zoomBy(factor, anchorX = width / 2, anchorY = height / 2) {
    if (!width || !height) return;
    const minZoom = Math.min(0.45, (vietnamBaseScale * 0.45) / Math.max(1, currentBaseScale));
    const maxZoom = Math.max(32, (vietnamBaseScale * 2048) / Math.max(1, currentBaseScale));
    const nextZoom = Math.max(minZoom, Math.min(maxZoom, zoom * factor));
    const ratio = nextZoom / zoom;
    panX = (anchorX - width / 2) * (1 - ratio) + panX * ratio;
    panY = (anchorY - height / 2) * (1 - ratio) + panY * ratio;
    zoom = nextZoom;
    scheduleDraw();
  }

  function resetView() {
    viewBounds = null;
    zoom = 1;
    panX = 0;
    panY = 0;
    draw();
  }

  function tracePolygon(ring) {
    ring.forEach((pt, idx) => {
      const [x, y] = currentProject(pt);
      if (idx === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    });
  }

  function drawHaloText(text, x, y, fill, font, align = "center") {
    ctx.font = font;
    ctx.textAlign = align;
    ctx.textBaseline = "middle";
    ctx.lineJoin = "round";
    ctx.lineWidth = 3.2;
    ctx.strokeStyle = "rgba(4, 12, 29, 0.92)";
    ctx.strokeText(text, x, y);
    ctx.fillStyle = fill;
    ctx.fillText(text, x, y);
    ctx.textBaseline = "alphabetic";
  }

  function drawGraticule() {
    ctx.save();
    ctx.strokeStyle = "rgba(0, 212, 255, 0.065)";
    ctx.lineWidth = 0.7;
    ctx.font = '500 9.5px "JetBrains Mono", Consolas, monospace';
    ctx.fillStyle = "rgba(111, 148, 184, 0.55)";

    for (let lon = 100; lon <= 116; lon += 2) {
      const [x1, y1] = currentProject([lon, 6]);
      const [x2, y2] = currentProject([lon, 25]);
      ctx.beginPath();
      ctx.moveTo(x1, y1);
      ctx.lineTo(x2, y2);
      ctx.stroke();
      if (x1 > 34 && x1 < width - 34) {
        ctx.textAlign = "center";
        ctx.fillText(lon + "°Đ", x1, 14);
      }
    }
    for (let lat = 8; lat <= 24; lat += 2) {
      const [x1, y1] = currentProject([98, lat]);
      const [x2, y2] = currentProject([118, lat]);
      ctx.beginPath();
      ctx.moveTo(x1, y1);
      ctx.lineTo(x2, y2);
      ctx.stroke();
      if (y1 > 28 && y1 < height - 48) {
        ctx.textAlign = "left";
        ctx.fillText(lat + "°B", 8, y1 - 3);
      }
    }
    ctx.restore();
  }

  function drawAdministrativeLabels(counts) {
    const placed = [];
    const overlaps = (box) =>
      placed.some(
        (b) =>
          !(box.x2 < b.x1 || box.x1 > b.x2 || box.y2 < b.y1 || box.y1 > b.y2),
      );
    const tryPlace = (text, x, y, fill, font, padX = 5, padY = 3, dotColor = null) => {
      if (x < 34 || x > width - 34 || y < 22 || y > height - 34) return false;
      ctx.font = font;
      const w = ctx.measureText(text).width + padX * 2 + (dotColor ? 8 : 0);
      const h = 14 + padY;
      const box = { x1: x - w / 2, y1: y - h / 2, x2: x + w / 2, y2: y + h / 2 };
      if (overlaps(box)) return false;
      placed.push(box);
      if (dotColor) {
        ctx.beginPath();
        ctx.arc(x - w / 2 + 4, y, 2.5, 0, Math.PI * 2);
        ctx.fillStyle = dotColor;
        ctx.fill();
        drawHaloText(text, x + 4, y, fill, font, "center");
      } else {
        drawHaloText(text, x, y, fill, font, "center");
      }
      return true;
    };

    // 1. Nhãn quốc gia lân cận & Biển Đông (khi chưa bật nền đường phố)
    if (!streetBasemap) {
      for (const [text, lng, lat] of CC_REGION_LABELS) {
        const [x, y] = currentProject([lng, lat]);
        const isArchipelago = text.startsWith("QĐ.");
        tryPlace(
          text,
          x,
          y,
          isArchipelago ? "rgba(126, 214, 245, 0.72)" : "rgba(116, 152, 186, 0.52)",
          isArchipelago
            ? '600 9.5px "Inter", "Segoe UI", sans-serif'
            : '700 10px "Chakra Petch", "Segoe UI", sans-serif',
          4,
          2,
        );
      }
    }

    // 2. Xếp ưu tiên nhãn tỉnh/thành: tỉnh đang chọn -> có dữ liệu -> đô thị lớn -> tỉnh đủ rộng
    const candidates = provinces.map((p, idx) => {
      const anchor = provinceAnchors[idx];
      const [x, y] = currentProject([anchor.lng, anchor.lat]);
      const [left, top] = currentProject([anchor.box[0], anchor.box[3]]);
      const [right, bottom] = currentProject([anchor.box[2], anchor.box[1]]);
      const boxW = Math.abs(right - left);
      const boxH = Math.abs(bottom - top);
      const count = counts[idx] || 0;
      const isSelected = idx === selectedZone;
      const priority = isSelected
        ? 100000
        : count > 0
          ? 10000 + count
          : anchor.isMajorCity
            ? 5000 - idx
            : boxW * boxH;
      return {
        idx,
        name: cities[idx]?.name || p.name,
        x,
        y,
        boxW,
        boxH,
        count,
        isSelected,
        isMajorCity: anchor.isMajorCity,
        inMacro: macro === "all" || macroOfCode(p.code) === macro,
        priority,
      };
    });

    candidates.sort((a, b) => b.priority - a.priority);

    const zoomedIn = currentBaseScale * zoom > vietnamBaseScale * 1.35 || selectedZone >= 0;

    for (const c of candidates) {
      const bigEnough = c.boxW >= 34 || c.boxH >= 20;
      if (!c.isSelected && !c.isMajorCity && c.count === 0 && !(zoomedIn && bigEnough)) {
        continue;
      }
      if (!c.isSelected && !bigEnough && !c.isMajorCity && c.count === 0) {
        continue;
      }

      const labelText =
        c.count > 0 && (c.isSelected || zoomedIn || c.isMajorCity)
          ? c.name + " (" + fmt(c.count) + ")"
          : c.name;
      const font = c.isSelected
        ? '700 12px "Inter", "Segoe UI", sans-serif'
        : c.count > 0 || c.isMajorCity
          ? '600 10.5px "Inter", "Segoe UI", sans-serif'
          : '500 10px "Inter", "Segoe UI", sans-serif';
      const fill = c.isSelected
        ? "#ffffff"
        : !c.inMacro
          ? "rgba(136, 168, 198, 0.55)"
          : c.count > 0
            ? "#dff9ff"
            : c.isMajorCity
              ? "#a9d6f5"
              : "rgba(168, 199, 226, 0.8)";

      tryPlace(
        labelText,
        c.x,
        c.y,
        fill,
        font,
        4,
        2,
        c.isMajorCity && !zoomedIn ? "#38f5ff" : null,
      );
    }
  }

  function draw() {
    if (!width || !height) return;
    ctx.clearRect(0, 0, width, height);
    pinTargets = [];

    const activeBounds = viewBounds || defaultBounds();
    const [wx0, wy0, wx1, wy1] = worldBounds(activeBounds);
    vietnamBaseScale = scaleForBounds(VIETNAM_BOUNDS);
    currentBaseScale = scaleForBounds(activeBounds);
    const pixelScale = currentBaseScale * zoom;
    const midWx = (wx0 + wx1) / 2;
    const midWy = (wy0 + wy1) / 2;
    const ox = width / 2 - midWx * pixelScale + panX;
    const oy = height / 2 - midWy * pixelScale + panY;

    currentProject = ([lng, lat]) => {
      const [wx, wy] = ccWorldPoint([lng, lat]);
      return [ox + wx * pixelScale, oy + wy * pixelScale];
    };
    currentUnproject = (px, py) => {
      const wx = (px - ox) / pixelScale;
      const wy = (py - oy) / pixelScale;
      return ccUnprojectWorld([wx, wy]);
    };

    let tileStatus = null;
    if (streetBasemap && tileLayer) {
      tileStatus = tileLayer.draw(ctx, { ox, oy, pixelScale, width, height });
    } else {
      // Nền địa giới: lưới kinh vĩ độ + quốc gia lân cận + đường bao quốc gia & hải đảo
      drawGraticule();

      for (const r of GEO.near) {
        if (!r.length) continue;
        ctx.beginPath();
        tracePolygon(r);
        ctx.closePath();
        ctx.fillStyle = "#07162b";
        ctx.strokeStyle = "rgba(44, 96, 148, 0.48)";
        ctx.lineWidth = 0.75;
        ctx.fill();
        ctx.stroke();
      }

      // Hào quang biên giới quốc gia + hải đảo (Phú Quốc, Côn Đảo, Hoàng Sa, Trường Sa)
      ctx.save();
      for (const r of GEO.land) {
        if (!r.length) continue;
        ctx.beginPath();
        tracePolygon(r);
        ctx.closePath();
        ctx.fillStyle = "#0a2244";
        ctx.strokeStyle = "rgba(0, 229, 255, 0.24)";
        ctx.lineWidth = 4.5;
        ctx.fill();
        ctx.stroke();
      }
      ctx.restore();
    }

    // 34 tỉnh/thành địa giới hành chính
    const counts = activeCounts();
    for (let i = 0; i < provinces.length; i++) {
      const p = provinces[i];
      const inMacro = macro === "all" || macroOfCode(p.code) === macro;
      const isSelected = i === selectedZone;
      const isHovered = i === hoveredZone;
      const count = counts[i] || 0;

      for (const rings of p.polys) {
        ctx.beginPath();
        for (const ring of rings) {
          tracePolygon(ring);
          ctx.closePath();
        }
        ctx.fillStyle = isSelected
          ? "rgba(0, 229, 255, 0.24)"
          : isHovered
            ? "rgba(56, 245, 255, 0.16)"
            : !inMacro
              ? streetBasemap
                ? "rgba(5, 13, 31, 0.35)"
                : "rgba(7, 20, 42, 0.55)"
              : colorForCount(count, streetBasemap);
        ctx.strokeStyle = isSelected
          ? "#72f7ff"
          : isHovered
            ? "#38f5ff"
            : inMacro
              ? streetBasemap
                ? "rgba(103, 232, 249, 0.72)"
                : "rgba(122, 214, 255, 0.62)"
              : "rgba(64, 114, 160, 0.32)";
        ctx.lineWidth = isSelected ? 2.2 : isHovered ? 1.6 : streetBasemap ? 1.1 : 0.95;
        if (isSelected) {
          ctx.shadowColor = "rgba(0, 229, 255, 0.55)";
          ctx.shadowBlur = 12;
        }
        ctx.fill("evenodd");
        ctx.stroke();
        ctx.shadowBlur = 0;
      }
    }

    // Viền quốc gia và quần đảo sắc nét đè trên lớp tô tỉnh
    if (!streetBasemap) {
      for (const r of GEO.land) {
        if (!r.length) continue;
        ctx.beginPath();
        tracePolygon(r);
        ctx.closePath();
        ctx.strokeStyle = "rgba(110, 231, 255, 0.78)";
        ctx.lineWidth = 1.2;
        ctx.stroke();
      }
    }

    // Nhãn địa giới hành chính 34 tỉnh/thành & vùng lân cận
    drawAdministrativeLabels(counts);

    // Chấm dữ liệu lớp đang chọn (cluster theo lưới màn hình)
    const rows = (
      layer === "drivers" ? mapDrivers : layer === "tickets" ? mapTickets : mapOrders
    ).filter(
      (r) =>
        hasPoint(r) &&
        (selectedZone < 0 || selectedZone >= outsideZone || r.zone === selectedZone),
    );

    const clusters = new Map();
    for (const row of rows) {
      const [x, y] = currentProject([row.lng, row.lat]);
      if (x < -10 || x > width + 10 || y < -10 || y > height + 10) continue;
      const key = Math.round(x / 18) + ":" + Math.round(y / 18);
      if (!clusters.has(key)) clusters.set(key, { x, y, items: [] });
      clusters.get(key).items.push(row);
    }

    for (const cluster of clusters.values()) {
      const { x, y, items } = cluster;
      const isDriver = layer === "drivers";
      const isTicket = layer === "tickets";
      const hasAlert = items.some((it) => it.late || it.overdue);
      const color = hasAlert
        ? "#ff4d6a"
        : isDriver
          ? "#10e89b"
          : isTicket
            ? "#f59e0b"
            : "#00e5ff";
      const r = items.length > 1 ? Math.min(13, 6 + Math.log2(items.length) * 2.2) : 4.5;

      ctx.beginPath();
      ctx.arc(x, y, r + 4, 0, Math.PI * 2);
      ctx.fillStyle = color + "33";
      ctx.fill();

      ctx.beginPath();
      ctx.arc(x, y, r, 0, Math.PI * 2);
      ctx.fillStyle = color;
      ctx.strokeStyle = "#040c1d";
      ctx.lineWidth = 1.4;
      ctx.fill();
      ctx.stroke();

      if (items.length > 1) {
        ctx.font = '700 10px "JetBrains Mono", Consolas, monospace';
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        ctx.fillStyle = "#040c1d";
        ctx.fillText(String(items.length), x, y + 0.5);
        ctx.textBaseline = "alphabetic";
      }

      pinTargets.push({ x, y, r: r + 5, items });
    }

    if (!rows.length) {
      drawHaloText(
        layer === "drivers"
          ? "Chưa có tài xế nào phát GPS trong 3 phút gần nhất."
          : layer === "tickets"
            ? "Chưa có hồ sơ CSKH có tọa độ trong bộ lọc này."
            : "Chưa có đơn hàng có tọa độ trong kỳ này.",
        width / 2,
        height - 34,
        "#9bc1e2",
        '600 12px "Inter", "Segoe UI", sans-serif',
      );
    }

    updateAttribution(tileStatus);
  }

  function showTooltip(clientX, clientY, title, lines) {
    const rect = canvas.getBoundingClientRect();
    tooltip.replaceChildren();
    const strong = document.createElement("strong");
    strong.textContent = title;
    tooltip.append(strong);
    for (const lineText of lines) {
      const div = document.createElement("div");
      div.textContent = lineText;
      tooltip.append(div);
    }
    tooltip.hidden = false;
    const x = clientX - rect.left + 12;
    const y = clientY - rect.top - 10;
    tooltip.style.left = Math.min(rect.width - 210, Math.max(8, x)) + "px";
    tooltip.style.top = Math.min(rect.height - 76, Math.max(8, y)) + "px";
  }

  function findPinAt(x, y) {
    for (let i = pinTargets.length - 1; i >= 0; i--) {
      const t = pinTargets[i];
      if (Math.hypot(t.x - x, t.y - y) <= t.r) return t;
    }
    return null;
  }

  canvas.addEventListener("pointerdown", (e) => {
    if (e.button !== 0 || !e.isPrimary) return;
    moved = false;
    drag = { id: e.pointerId, x: e.clientX, y: e.clientY };
    canvas.setPointerCapture(e.pointerId);
  });

  canvas.addEventListener("pointermove", (e) => {
    if (drag?.id === e.pointerId) {
      const dx = e.clientX - drag.x;
      const dy = e.clientY - drag.y;
      if (!moved && Math.hypot(dx, dy) < 4) return;
      moved = true;
      panX += dx;
      panY += dy;
      drag.x = e.clientX;
      drag.y = e.clientY;
      tooltip.hidden = true;
      scheduleDraw();
      return;
    }

    if (drag || !currentUnproject) return;
    const rect = canvas.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;

    const pin = findPinAt(x, y);
    canvas.style.cursor = pin ? "pointer" : "grab";
    if (pin) {
      const sample = pin.items[0];
      const zoneName = cities[sample.zone]?.name || "Chưa có tọa độ";
      if (pin.items.length > 1) {
        const labelType =
          layer === "drivers" ? "tài xế" : layer === "tickets" ? "hồ sơ CSKH" : "đơn hàng";
        showTooltip(e.clientX, e.clientY, zoneName, [
          fmt(pin.items.length) + " " + labelType + " tại cụm này",
          "Bấm để mở danh sách chi tiết trong cụm",
        ]);
      } else {
        showTooltip(
          e.clientX,
          e.clientY,
          sample.code || (layer === "drivers" ? "Tài xế" : "Bản ghi"),
          [
            "Khu vực: " + zoneName,
            layer === "drivers"
              ? (sample.busy ? "Đang giao" : sample.ready ? "Sẵn sàng" : "Online") +
                " · " + (sample.vehicle_type || "Xe máy")
              : "Trạng thái: " + (callbacks.statusLabel?.(sample.status) || sample.status || "—"),
          ],
        );
      }
      return;
    }

    const [lng, lat] = currentUnproject(x, y);
    const idx = provinceAt(lng, lat);
    if (idx !== hoveredZone) {
      hoveredZone = idx;
      scheduleDraw();
    }
    if (idx >= 0) {
      showTooltip(e.clientX, e.clientY, cities[idx].name, [
        "Đơn hàng: " + fmt(provinceCounts[idx]),
        "Hồ sơ CSKH: " + fmt(provinceTicketCounts[idx]),
        "Tài xế (GPS ≤3p): " + fmt(provinceDriverCounts[idx]),
      ]);
    } else {
      tooltip.hidden = true;
    }
  });

  canvas.addEventListener("lostpointercapture", () => {
    drag = null;
  });

  canvas.addEventListener("mouseleave", () => {
    tooltip.hidden = true;
    if (hoveredZone !== -1) {
      hoveredZone = -1;
      scheduleDraw();
    }
  });

  canvas.addEventListener("wheel", (e) => {
    e.preventDefault();
    const rect = canvas.getBoundingClientRect();
    const unit = e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? height : 1;
    const delta = Math.max(-300, Math.min(300, e.deltaY * unit));
    zoomBy(
      Math.exp(-delta * 0.002),
      e.clientX - rect.left,
      e.clientY - rect.top,
    );
  }, { passive: false });

  canvas.addEventListener("keydown", (e) => {
    switch (e.key) {
      case "+":
      case "=":
        zoomBy(1.3);
        break;
      case "-":
        zoomBy(1 / 1.3);
        break;
      case "Home":
        resetView();
        break;
      case "ArrowLeft":
        panX += 60;
        scheduleDraw();
        break;
      case "ArrowRight":
        panX -= 60;
        scheduleDraw();
        break;
      case "ArrowUp":
        panY += 60;
        scheduleDraw();
        break;
      case "ArrowDown":
        panY -= 60;
        scheduleDraw();
        break;
      default:
        return;
    }
    e.preventDefault();
  });

  canvas.addEventListener("click", (e) => {
    if (moved || !currentUnproject) return;
    const rect = canvas.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;
    const pin = findPinAt(x, y);
    if (pin) {
      if (pin.items.length === 1) {
        callbacks.onSelectItem?.(layer, pin.items[0]);
      } else if (callbacks.onSelectCluster) {
        callbacks.onSelectCluster(layer, pin.items);
      } else {
        callbacks.onSelectItem?.(layer, pin.items[0]);
      }
      return;
    }
    const [lng, lat] = currentUnproject(x, y);
    const idx = provinceAt(lng, lat);
    if (idx >= 0 && idx !== selectedZone && callbacks.onSelectZone) {
      callbacks.onSelectZone(idx);
    }
  });

  new ResizeObserver(() => {
    const rect = canvas.getBoundingClientRect();
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    width = rect.width;
    height = rect.height;
    canvas.width = Math.round(width * dpr);
    canvas.height = Math.round(height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    draw();
  }).observe(canvas.parentElement);

  return {
    setData,
    setMacro,
    setLayer,
    setStreetBasemap,
    setSelectedZone,
    getMacroOfCode: macroOfCode,
    zoomToDataRegion,
    zoomToPoints,
    zoomBy,
    resetView,
    draw,
  };
}
