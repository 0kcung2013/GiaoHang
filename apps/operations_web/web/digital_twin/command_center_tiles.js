"use strict";

// Web Mercator projection helpers & dark-HUD OpenFreeMap vector tile renderer
// shared with command_center_map.js so administrative boundaries and street tiles align pixel-for-pixel.
function ccWorldPoint([lng, lat]) {
  const clampedLat = Math.max(-85, Math.min(85, lat));
  return [
    (lng + 180) / 360,
    (1 - Math.asinh(Math.tan((clampedLat * Math.PI) / 180)) / Math.PI) / 2,
  ];
}

function ccUnprojectWorld([wx, wy]) {
  return [
    wx * 360 - 180,
    (Math.atan(Math.sinh(Math.PI * (1 - 2 * wy))) * 180) / Math.PI,
  ];
}

function createCommandCenterTileLayer(onTilesUpdated) {
  const cache = new Map();
  let template = null;
  let retryAt = 0;

  async function ensureSource() {
    if (Date.now() < retryAt || template) return;
    retryAt = Infinity;
    try {
      const response = await fetch("https://tiles.openfreemap.org/planet");
      if (!response.ok) throw new Error("tile metadata failed");
      const data = await response.json();
      const url = data?.tiles?.[0];
      if (!url || !url.startsWith("https://tiles.openfreemap.org/")) {
        throw new Error("invalid tile url");
      }
      template = url;
    } catch {
      retryAt = Date.now() + 15000;
    }
    onTilesUpdated?.();
  }

  function renderTile(buffer) {
    if (typeof TileDecoder === "undefined") return null;
    const tile = new TileDecoder.VectorTile(new TileDecoder.Pbf(buffer));
    const image = document.createElement("canvas");
    image.width = image.height = 512;
    const g = image.getContext("2d");
    g.fillStyle = "#061428";
    g.fillRect(0, 0, 512, 512);

    const order = [
      "landcover",
      "park",
      "water",
      "waterway",
      "transportation",
      "building",
    ];

    for (const name of order) {
      const layer = tile.layers[name];
      if (!layer) continue;
      const k = 512 / layer.extent;

      for (let i = 0; i < layer.length; i++) {
        const feature = layer.feature(i);
        if (feature.type !== 2 && feature.type !== 3) continue;
        const paths = feature.loadGeometry();
        const isBuilding = name === "building";
        const isWater = name === "water" || name === "waterway";
        const lift = isBuilding
          ? Math.min(10, Math.max(1, Number(feature.properties.render_height) || 4) * 0.2)
          : 0;

        const trace = (offset) => {
          g.beginPath();
          for (const ring of paths) {
            ring.forEach(({ x, y }, idx) => {
              const px = x * k - offset * 0.25;
              const py = y * k - offset;
              if (idx === 0) g.moveTo(px, py);
              else g.lineTo(px, py);
            });
            if (feature.type === 3) g.closePath();
          }
        };

        trace(0);
        if (feature.type === 3) {
          g.fillStyle = isWater
            ? "#07223d"
            : isBuilding
              ? "#153252"
              : name === "transportation"
                ? "#1b3a5c"
                : "#0b2538";
          g.fill("evenodd");
          if (isBuilding) {
            trace(lift);
            g.fillStyle = "#234e78";
            g.fill("evenodd");
          }
        } else {
          const roadClass = feature.properties.class;
          const isMajor =
            roadClass === "motorway" ||
            roadClass === "trunk" ||
            roadClass === "primary";
          g.strokeStyle = isWater
            ? "#134770"
            : isMajor
              ? "#38bdf8"
              : "#244b70";
          g.lineWidth = isMajor ? 2.4 : 1.1;
          g.stroke();
        }
      }
    }
    return image;
  }

  function requestTile(z, x, y) {
    const key = z + "/" + x + "/" + y;
    const existing = cache.get(key);
    if (existing && (!existing.retry || existing.retry > Date.now())) {
      cache.delete(key);
      cache.set(key, existing);
      return existing;
    }
    const entry = {};
    cache.set(key, entry);
    const url = template.replace("{z}", z).replace("{x}", x).replace("{y}", y);
    fetch(url)
      .then(async (response) => {
        if (!response.ok) throw new Error("tile fetch failed");
        entry.image = renderTile(new Uint8Array(await response.arrayBuffer()));
      })
      .catch(() => {
        entry.retry = Date.now() + 15000;
      })
      .finally(() => onTilesUpdated?.());

    while (cache.size > 140) {
      cache.delete(cache.keys().next().value);
    }
    return entry;
  }

  function draw(ctx, { ox, oy, pixelScale, width, height }) {
    if (!template) {
      ensureSource();
      return {
        pending: !Number.isFinite(retryAt),
        failed: Number.isFinite(retryAt) && retryAt > 0,
      };
    }

    const z = Math.max(4, Math.min(14, Math.round(Math.log2(pixelScale / 320))));
    const count = 2 ** z;
    const size = pixelScale / count;
    const x0 = Math.max(0, Math.floor(-ox / size));
    const x1 = Math.min(count - 1, Math.floor((width - ox) / size));
    const y0 = Math.max(0, Math.floor(-oy / size));
    const y1 = Math.min(count - 1, Math.floor((height - oy) / size));

    let pending = false;
    let failed = false;

    for (let y = y0; y <= y1; y++) {
      for (let x = x0; x <= x1; x++) {
        const tile = requestTile(z, x, y);
        if (tile.image) {
          ctx.drawImage(tile.image, ox + x * size, oy + y * size, size + 0.4, size + 0.4);
        } else if (tile.retry) {
          failed = true;
        } else {
          pending = true;
        }
      }
    }

    return { pending, failed };
  }

  return { draw };
}
