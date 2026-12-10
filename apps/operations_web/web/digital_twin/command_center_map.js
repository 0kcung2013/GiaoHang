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
  let fullProvinceExtent = false;
  let neighborAlpha = 1;
  let animFromBounds = null;
  let animToBounds = null;
  let animFromNeighbor = 1;
  let animToNeighbor = 1;
  let animStartMs = 0;
  let miniNationalRect = null;
  let detachedInsetRect = null;
  const TRANSITION_MS = 420;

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

  // Tính sẵn vị trí nhãn, khung đất liền chính & phần hải đảo xa bờ của từng tỉnh/thành.
  const provinceAnchors = provinces.map((p, idx) => {
    let bestBox = [106, 16, 106, 16];
    let bestArea = -1;
    let totalW = Infinity, totalS = Infinity, totalE = -Infinity, totalN = -Infinity;
    const polyBoxes = [];
    for (const poly of p.polys) {
      const box = bounds(poly[0]);
      const area = (box[2] - box[0]) * (box[3] - box[1]);
      polyBoxes.push({ poly, box, area });
      if (area > bestArea) {
        bestArea = area;
        bestBox = box;
      }
      if (box[0] < totalW) totalW = box[0];
      if (box[1] < totalS) totalS = box[1];
      if (box[2] > totalE) totalE = box[2];
      if (box[3] > totalN) totalN = box[3];
    }
    const padNear = 0.3 * Math.max(bestBox[2] - bestBox[0], bestBox[3] - bestBox[1]);
    let mainW = bestBox[0], mainS = bestBox[1], mainE = bestBox[2], mainN = bestBox[3];
    let offW = Infinity, offS = Infinity, offE = -Infinity, offN = -Infinity;
    const detachedPolys = [];
    for (const item of polyBoxes) {
      const b = item.box;
      const overlapsNear =
        !(b[2] < bestBox[0] - padNear ||
          b[0] > bestBox[2] + padNear ||
          b[3] < bestBox[1] - padNear ||
          b[1] > bestBox[3] + padNear);
      if (overlapsNear) {
        if (b[0] < mainW) mainW = b[0];
        if (b[1] < mainS) mainS = b[1];
        if (b[2] > mainE) mainE = b[2];
        if (b[3] > mainN) mainN = b[3];
      } else {
        detachedPolys.push(item.poly);
        if (b[0] < offW) offW = b[0];
        if (b[1] < offS) offS = b[1];
        if (b[2] > offE) offE = b[2];
        if (b[3] > offN) offN = b[3];
      }
    }
    const cityGeo = idx < GEO.cities.length ? GEO.cities[idx] : null;
    return {
      lng: cityGeo ? cityGeo.lon : (bestBox[0] + bestBox[2]) / 2,
      lat: cityGeo ? cityGeo.lat : (bestBox[1] + bestBox[3]) / 2,
      box: bestBox,
      mainBox: [mainW, mainS, mainE, mainN],
      totalBox: [totalW, totalS, totalE, totalN],
      detachedPolys,
      detachedBox: detachedPolys.length ? [offW, offS, offE, offN] : null,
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

  function padGeoBox([w, s, e, n], ratio = 0.14) {
    const sw = Math.max(0.28, e - w);
    const sh = Math.max(0.28, n - s);
    return [w - sw * ratio, s - sh * ratio, e + sw * ratio, n + sh * ratio];
  }

  function defaultBounds() {
    if (selectedZone >= 0 && selectedZone < outsideZone) {
      const anchor = provinceAnchors[selectedZone];
      if (anchor) {
        return padGeoBox(
          fullProvinceExtent ? anchor.totalBox : anchor.mainBox,
          0.14,
        );
      }
      return provinceBounds([selectedZone]);
    }
    if (macro === "all") return MAINLAND_BOUNDS;
    const matching = [];
    for (let i = 0; i < provinces.length; i++) {
      if (macroOfCode(provinces[i].code) === macro) matching.push(i);
    }
    return provinceBounds(matching);
  }

  function interpolatedBounds() {
    const target = viewBounds || defaultBounds();
    if (!animStartMs || !animFromBounds || !animToBounds) return target;
    const elapsed = performance.now() - animStartMs;
    const raw = Math.max(0, Math.min(1, elapsed / TRANSITION_MS));
    const t = 1 - Math.pow(1 - raw, 3);
    neighborAlpha = animFromNeighbor + (animToNeighbor - animFromNeighbor) * t;
    if (raw >= 1) {
      animStartMs = 0;
      neighborAlpha = animToNeighbor;
      return animToBounds;
    }
    scheduleDraw();
    return [
      animFromBounds[0] + (animToBounds[0] - animFromBounds[0]) * t,
      animFromBounds[1] + (animToBounds[1] - animFromBounds[1]) * t,
      animFromBounds[2] + (animToBounds[2] - animFromBounds[2]) * t,
      animFromBounds[3] + (animToBounds[3] - animFromBounds[3]) * t,
    ];
  }

  function computeQuantiles(counts) {
    const nonZero = counts.filter((v) => v > 0).sort((a, b) => a - b);
    if (!nonZero.length) return [0, 0, 0, 0];
    const at = (q) => nonZero[Math.min(nonZero.length - 1, Math.floor(q * (nonZero.length - 1)))];
    return [at(0.25), at(0.5), at(0.75), nonZero[nonZero.length - 1]];
  }

  function colorForCount(v, translucent) {
    if (!v || v <= 0) return translucent ? "rgba(226, 236, 245, 0.36)" : "#e2ecf5";
    const [q1, q2, q3] = quantiles;
    if (v >= q3 && q3 > 0) return translucent ? "rgba(2, 132, 199, 0.42)" : "#0284c7";
    if (v >= q2 && q2 > 0) return translucent ? "rgba(14, 165, 233, 0.36)" : "#38bdf8";
    if (v >= q1 && q1 > 0) return translucent ? "rgba(56, 189, 248, 0.3)" : "#7dd3fc";
    return translucent ? "rgba(125, 211, 252, 0.28)" : "#bae6fd";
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

  function startCameraTransition(prevBounds, prevNeighbor, nextSelected) {
    const nextNeighbor =
      nextSelected >= 0 && nextSelected < outsideZone ? 0 : 1;
    animFromBounds = prevBounds;
    animToBounds = defaultBounds();
    animFromNeighbor = prevNeighbor;
    animToNeighbor = nextNeighbor;
    animStartMs = performance.now();
  }

  function setSelectedZone(zoneIndex, options = {}) {
    const changed = zoneIndex !== selectedZone;
    const prevBounds = interpolatedBounds();
    const prevNeighbor = neighborAlpha;
    selectedZone = zoneIndex;
    if (changed) fullProvinceExtent = false;
    if ((changed && !options.preserveCamera) || options.forceReset) {
      viewBounds = null;
      zoom = 1;
      panX = 0;
      panY = 0;
      if (width > 0 && height > 0) {
        startCameraTransition(prevBounds, prevNeighbor, selectedZone);
      } else {
        neighborAlpha =
          selectedZone >= 0 && selectedZone < outsideZone ? 0 : 1;
      }
    } else if (!animStartMs) {
      neighborAlpha = selectedZone >= 0 && selectedZone < outsideZone ? 0 : 1;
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
    ctx.strokeStyle = "rgba(255, 255, 255, 0.9)";
    ctx.strokeText(text, x, y);
    ctx.fillStyle = fill;
    ctx.fillText(text, x, y);
    ctx.textBaseline = "alphabetic";
  }

  function drawGraticule() {
    ctx.save();
    ctx.strokeStyle = "rgba(15, 23, 42, 0.06)";
    ctx.lineWidth = 0.7;
    ctx.font = '500 9.5px "JetBrains Mono", Consolas, monospace';
    ctx.fillStyle = "rgba(100, 116, 139, 0.72)";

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
          isArchipelago ? "rgba(3, 105, 161, 0.8)" : "rgba(100, 116, 139, 0.65)",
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
        ? "#0f172a"
        : !c.inMacro
          ? "rgba(100, 116, 139, 0.55)"
          : c.count > 0
            ? "#0f172a"
            : c.isMajorCity
              ? "#1e293b"
              : "rgba(51, 65, 85, 0.82)";

      tryPlace(
        labelText,
        c.x,
        c.y,
        fill,
        font,
        4,
        2,
        c.isMajorCity && !zoomedIn ? "#0284c7" : null,
      );
    }
  }

  function drawIsolatedRadarPedestal() {
    const cx = width * 0.49;
    const cy = height * 0.54;
    const maxR = Math.min(width, height) * 0.44;
    ctx.save();
    ctx.translate(cx, cy + 12);
    ctx.scale(1, 0.74);
    [maxR * 0.46, maxR * 0.74, maxR].forEach((r, idx) => {
      ctx.beginPath();
      ctx.arc(0, 0, r, 0, Math.PI * 2);
      ctx.strokeStyle =
        idx === 1 ? "rgba(2, 132, 199, 0.22)" : "rgba(2, 132, 199, 0.1)";
      ctx.lineWidth = idx === 1 ? 1.4 : 0.9;
      ctx.stroke();
    });
    ctx.restore();
  }

  function drawSelectedProvince3D(p) {
    const lift = Math.max(0, 1 - neighborAlpha) * 6;
    const traceAll = (dx, dy) => {
      ctx.beginPath();
      for (const rings of p.polys) {
        for (const ring of rings) {
          ring.forEach((pt, idx) => {
            const [x, y] = currentProject(pt);
            if (idx === 0) ctx.moveTo(x + dx, y + dy);
            else ctx.lineTo(x + dx, y + dy);
          });
          ctx.closePath();
        }
      }
    };

    ctx.save();
    traceAll(8, 20 - lift);
    ctx.fillStyle = "rgba(15, 23, 42, 0.14)";
    ctx.fill("evenodd");
    ctx.restore();

    const layers = 8;
    for (let i = layers; i >= 1; i--) {
      const t = 1 - i / layers;
      traceAll(i * 0.65, i * 2.0 - lift);
      ctx.fillStyle =
        "rgb(" +
        Math.round(14 + t * 18) +
        "," +
        Math.round(116 + t * 50) +
        "," +
        Math.round(176 + t * 50) +
        ")";
      ctx.fill("evenodd");
    }

    traceAll(0, -lift);
    const grad = ctx.createRadialGradient(
      width * 0.45,
      height * 0.42,
      20,
      width * 0.5,
      height * 0.5,
      Math.max(140, Math.min(width, height) * 0.48),
    );
    grad.addColorStop(0, streetBasemap ? "rgba(56, 189, 248, 0.34)" : "#7dd3fc");
    grad.addColorStop(0.55, streetBasemap ? "rgba(14, 165, 233, 0.3)" : "#38bdf8");
    grad.addColorStop(1, streetBasemap ? "rgba(2, 132, 199, 0.28)" : "#0284c7");
    ctx.fillStyle = grad;
    ctx.fill("evenodd");

    if (!streetBasemap) {
      ctx.save();
      traceAll(0, -lift);
      ctx.clip("evenodd");
      ctx.strokeStyle = "rgba(255, 255, 255, 0.22)";
      ctx.lineWidth = 0.75;
      for (let x = 0; x < width; x += 22) {
        ctx.beginPath();
        ctx.moveTo(x, 0);
        ctx.lineTo(x, height);
        ctx.stroke();
      }
      for (let y = 0; y < height; y += 22) {
        ctx.beginPath();
        ctx.moveTo(0, y);
        ctx.lineTo(width, y);
        ctx.stroke();
      }
      ctx.restore();
    }

    [
      [6.5, "rgba(2, 132, 199, 0.16)"],
      [2.6, "rgba(2, 132, 199, 0.72)"],
      [1.2, "#ffffff"],
    ].forEach(([lw, col]) => {
      traceAll(0, -lift);
      ctx.strokeStyle = col;
      ctx.lineWidth = lw;
      ctx.lineJoin = "round";
      ctx.stroke();
    });
  }

  function drawIsolatedInsets() {
    miniNationalRect = null;
    detachedInsetRect = null;
    if (
      selectedZone < 0 ||
      selectedZone >= outsideZone ||
      streetBasemap ||
      neighborAlpha > 0.25 ||
      width < 340 ||
      height < 240
    ) {
      return;
    }

    const mw = 82, mh = 110, mx = 10, my = height - mh - 26;
    miniNationalRect = { x: mx, y: my, w: mw, h: mh };
    ctx.save();
    ctx.fillStyle = "rgba(255, 255, 255, 0.94)";
    ctx.strokeStyle = "#cbd5e1";
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.roundRect(mx, my, mw, mh, 6);
    ctx.fill();
    ctx.stroke();

    ctx.fillStyle = "#475569";
    ctx.font = '700 8.5px "JetBrains Mono", Consolas, monospace';
    ctx.textAlign = "center";
    ctx.fillText("TOÀN QUỐC", mx + mw / 2, my + 12);

    const [nwx0, nwy0, nwx1, nwy1] = worldBounds(MAINLAND_BOUNDS);
    const ms = Math.min((mw - 12) / (nwx1 - nwx0), (mh - 22) / (nwy1 - nwy0));
    const mox = mx + mw / 2 - ((nwx0 + nwx1) / 2) * ms;
    const moy = my + 16 + (mh - 20) / 2 - ((nwy0 + nwy1) / 2) * ms;

    for (let i = 0; i < provinces.length; i++) {
      const isSel = i === selectedZone;
      for (const rings of provinces[i].polys) {
        ctx.beginPath();
        rings[0].forEach((pt, k) => {
          const [wx, wy] = ccWorldPoint(pt);
          const px = mox + wx * ms, py = moy + wy * ms;
          if (k === 0) ctx.moveTo(px, py);
          else ctx.lineTo(px, py);
        });
        ctx.closePath();
        ctx.fillStyle = isSel ? "#d97706" : "rgba(148, 163, 184, 0.45)";
        ctx.strokeStyle = isSel ? "#ffffff" : "rgba(100, 116, 139, 0.35)";
        ctx.lineWidth = isSel ? 1.1 : 0.35;
        ctx.fill();
        ctx.stroke();
      }
    }
    ctx.restore();

    const anchor = provinceAnchors[selectedZone];
    if (anchor?.detachedPolys?.length && anchor.detachedBox) {
      const dw = 104, dh = 70, dx = width - dw - 48, dy = height - dh - 26;
      detachedInsetRect = { x: dx, y: dy, w: dw, h: dh };
      ctx.save();
      ctx.fillStyle = "rgba(255, 255, 255, 0.95)";
      ctx.strokeStyle = "#cbd5e1";
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.roundRect(dx, dy, dw, dh, 6);
      ctx.fill();
      ctx.stroke();

      if (!fullProvinceExtent) {
        const [owx0, owy0, owx1, owy1] = worldBounds(
          padGeoBox(anchor.detachedBox, 0.12),
        );
        const os = Math.min(
          (dw - 16) / Math.max(1e-5, owx1 - owx0),
          (dh - 24) / Math.max(1e-5, owy1 - owy0),
        );
        const oox = dx + dw / 2 - ((owx0 + owx1) / 2) * os;
        const ooy = dy + 8 + (dh - 22) / 2 - ((owy0 + owy1) / 2) * os;
        for (const poly of anchor.detachedPolys) {
          ctx.beginPath();
          poly[0].forEach((pt, k) => {
            const [wx, wy] = ccWorldPoint(pt);
            const px = oox + wx * os, py = ooy + wy * os;
            if (k === 0) ctx.moveTo(px, py);
            else ctx.lineTo(px, py);
          });
          ctx.closePath();
          ctx.fillStyle = "#38bdf8";
          ctx.strokeStyle = "#0284c7";
          ctx.lineWidth = 1.2;
          ctx.fill();
          ctx.stroke();
        }
      }

      ctx.fillStyle = "#0369a1";
      ctx.font = '700 8.5px "Inter", "Segoe UI", sans-serif';
      ctx.textAlign = "center";
      ctx.fillText(
        fullProvinceExtent ? "Thu về vùng chính" : "Toàn địa giới / Đảo",
        dx + dw / 2,
        dy + dh - 7,
      );
      ctx.restore();
    }
  }

  function draw() {
    if (!width || !height) return;
    ctx.clearRect(0, 0, width, height);
    pinTargets = [];

    const isIsolated = selectedZone >= 0 && selectedZone < outsideZone;
    const legendEl = document.getElementById("mapLegend");
    if (legendEl) {
      legendEl.hidden = isIsolated && !streetBasemap && neighborAlpha <= 0.15;
    }

    const activeBounds = interpolatedBounds();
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
      drawGraticule();
      if (isIsolated) drawIsolatedRadarPedestal();

      if (neighborAlpha > 0.01) {
        ctx.save();
        ctx.globalAlpha = neighborAlpha;
        for (const r of GEO.near) {
          if (!r.length) continue;
          ctx.beginPath();
          tracePolygon(r);
          ctx.closePath();
          ctx.fillStyle = "#e2e8f0";
          ctx.strokeStyle = "rgba(148, 163, 184, 0.55)";
          ctx.lineWidth = 0.75;
          ctx.fill();
          ctx.stroke();
        }

        for (const r of GEO.land) {
          if (!r.length) continue;
          ctx.beginPath();
          tracePolygon(r);
          ctx.closePath();
          ctx.fillStyle = "#e2ecf5";
          ctx.strokeStyle = "rgba(2, 132, 199, 0.18)";
          ctx.lineWidth = 4.0;
          ctx.fill();
          ctx.stroke();
        }
        ctx.restore();
      }
    }

    const counts = activeCounts();
    if (neighborAlpha > 0.01 || streetBasemap) {
      ctx.save();
      if (!streetBasemap) ctx.globalAlpha = neighborAlpha;
      for (let i = 0; i < provinces.length; i++) {
        if (i === selectedZone) continue;
        const p = provinces[i];
        const inMacro = macro === "all" || macroOfCode(p.code) === macro;
        const isHovered = i === hoveredZone && !isIsolated;
        const count = counts[i] || 0;

        for (const rings of p.polys) {
          ctx.beginPath();
          for (const ring of rings) {
            tracePolygon(ring);
            ctx.closePath();
          }
          ctx.fillStyle = isHovered
            ? "rgba(2, 132, 199, 0.18)"
            : !inMacro || isIsolated
              ? streetBasemap
                ? "rgba(241, 245, 249, 0.52)"
                : "rgba(226, 232, 240, 0.65)"
              : colorForCount(count, streetBasemap);
          ctx.strokeStyle = isHovered
            ? "#0284c7"
            : inMacro && !isIsolated
              ? streetBasemap
                ? "rgba(2, 132, 199, 0.65)"
                : "rgba(255, 255, 255, 0.92)"
              : "rgba(148, 163, 184, 0.45)";
          ctx.lineWidth = isHovered ? 1.6 : streetBasemap ? 1.1 : 0.95;
          ctx.fill("evenodd");
          ctx.stroke();
        }
      }
      ctx.restore();
    }

    if (isIsolated && provinces[selectedZone]) {
      drawSelectedProvince3D(provinces[selectedZone]);
    }

    if (!streetBasemap && neighborAlpha > 0.01) {
      ctx.save();
      ctx.globalAlpha = neighborAlpha;
      for (const r of GEO.land) {
        if (!r.length) continue;
        ctx.beginPath();
        tracePolygon(r);
        ctx.closePath();
        ctx.strokeStyle = "rgba(2, 132, 199, 0.58)";
        ctx.lineWidth = 1.2;
        ctx.stroke();
      }
      ctx.restore();
    }

    if (!isIsolated || streetBasemap) {
      drawAdministrativeLabels(counts);
    } else if (provinces[selectedZone]) {
      const anchor = provinceAnchors[selectedZone];
      const [lx, ly] = currentProject([anchor.lng, anchor.lat]);
      const pName = (cities[selectedZone]?.name || provinces[selectedZone].name).toUpperCase();
      drawHaloText(
        pName,
        lx,
        ly - 14,
        "#0f172a",
        '700 13px "Inter", "Segoe UI", sans-serif',
      );
    }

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
        ? "#dc2626"
        : isDriver
          ? "#16a34a"
          : isTicket
            ? "#d97706"
            : "#0284c7";
      const r = items.length > 1 ? Math.min(13, 6 + Math.log2(items.length) * 2.2) : 4.5;

      ctx.beginPath();
      ctx.arc(x, y, r + 4, 0, Math.PI * 2);
      ctx.fillStyle = color + "2b";
      ctx.fill();

      ctx.beginPath();
      ctx.arc(x, y, r, 0, Math.PI * 2);
      ctx.fillStyle = color;
      ctx.strokeStyle = "#ffffff";
      ctx.lineWidth = 1.6;
      ctx.fill();
      ctx.stroke();

      if (items.length > 1) {
        ctx.font = '700 10px "JetBrains Mono", Consolas, monospace';
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        ctx.fillStyle = "#ffffff";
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
        "#475569",
        '600 12px "Inter", "Segoe UI", sans-serif',
      );
    }

    drawIsolatedInsets();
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

    if (selectedZone >= 0 && selectedZone < outsideZone && !streetBasemap) {
      const inMini =
        miniNationalRect &&
        x >= miniNationalRect.x &&
        x <= miniNationalRect.x + miniNationalRect.w &&
        y >= miniNationalRect.y &&
        y <= miniNationalRect.y + miniNationalRect.h;
      const inDetached =
        detachedInsetRect &&
        x >= detachedInsetRect.x &&
        x <= detachedInsetRect.x + detachedInsetRect.w &&
        y >= detachedInsetRect.y &&
        y <= detachedInsetRect.y + detachedInsetRect.h;
      canvas.style.cursor = inMini || inDetached ? "pointer" : "grab";
      tooltip.hidden = true;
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
      case "Escape":
        if (selectedZone >= 0 && callbacks.onSelectZone) {
          callbacks.onSelectZone(-1);
          break;
        }
        return;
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

    if (
      miniNationalRect &&
      x >= miniNationalRect.x &&
      x <= miniNationalRect.x + miniNationalRect.w &&
      y >= miniNationalRect.y &&
      y <= miniNationalRect.y + miniNationalRect.h
    ) {
      callbacks.onSelectZone?.(-1);
      return;
    }
    if (
      detachedInsetRect &&
      x >= detachedInsetRect.x &&
      x <= detachedInsetRect.x + detachedInsetRect.w &&
      y >= detachedInsetRect.y &&
      y <= detachedInsetRect.y + detachedInsetRect.h
    ) {
      const prevBounds = interpolatedBounds();
      fullProvinceExtent = !fullProvinceExtent;
      viewBounds = null;
      zoom = 1;
      panX = 0;
      panY = 0;
      startCameraTransition(prevBounds, neighborAlpha, selectedZone);
      draw();
      return;
    }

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
    if (selectedZone >= 0 && selectedZone < outsideZone && !streetBasemap) {
      if (idx !== selectedZone && callbacks.onSelectZone) {
        callbacks.onSelectZone(-1);
      }
      return;
    }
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
