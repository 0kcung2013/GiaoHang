// Tile coordinates and GPS pins share the same Web Mercator projection.
const tileCache = new Map();
let tileTemplate,
  metadataRetry = 0,
  tileFrame = 0;
function tilesChanged() {
  if (!tileFrame)
    tileFrame = requestAnimationFrame(() => {
      tileFrame = 0;
      if (cityDetail && snapshot) draw();
    });
}
async function loadTileSource() {
  if (Date.now() < metadataRetry || tileTemplate) return;
  metadataRetry = Infinity;
  try {
    const response = await fetch("https://tiles.openfreemap.org/planet");
    if (!response.ok) throw Error();
    const data = await response.json();
    const url = data.tiles[0];
    if (!url.startsWith("https://tiles.openfreemap.org/")) throw Error();
    tileTemplate = url;
  } catch {
    metadataRetry = Date.now() + 15000;
  }
  tilesChanged();
}
function renderVectorTile(buffer, z) {
  const tile = new TileDecoder.VectorTile(new TileDecoder.Pbf(buffer));
  const image = document.createElement("canvas");
  image.width = image.height = 512;
  const g = image.getContext("2d");
  g.fillStyle = "#152b31";
  g.fillRect(0, 0, 512, 512);
  for (const name of [
    "landcover",
    "park",
    "water",
    "waterway",
    "transportation",
    "building",
  ]) {
    const layer = tile.layers[name];
    if (!layer) continue;
    for (let i = 0; i < layer.length; i++) {
      const feature = layer.feature(i);
      if (feature.type !== 2 && feature.type !== 3) continue;
      const paths = feature.loadGeometry(),
        k = 512 / layer.extent;
      const building = name === "building",
        water = name === "water" || name === "waterway";
      const lift = building
        ? Math.min(
            12,
            Math.max(1, Number(feature.properties.render_height) || 4) * 0.22,
          )
        : 0;
      function trace(offset) {
        g.beginPath();
        for (const ring of paths) {
          ring.forEach(({ x, y }, i) =>
            i
              ? g.lineTo(x * k - offset * 0.25, y * k - offset)
              : g.moveTo(x * k - offset * 0.25, y * k - offset),
          );
          if (feature.type === 3) g.closePath();
        }
      }
      trace(0);
      if (feature.type === 3) {
        g.fillStyle = water
          ? "#103e51"
          : building
            ? "#304953"
            : name === "transportation"
              ? "#405660"
              : "#203b35";
        g.fill("evenodd");
        if (building) {
          trace(lift);
          g.fillStyle = "#52707d";
          g.fill("evenodd");
        }
      } else {
        const major = ["motorway", "trunk", "primary"].includes(
          feature.properties.class,
        );
        g.strokeStyle = water ? "#245568" : major ? "#8b8a72" : "#50636a";
        g.lineWidth = major ? 2.7 : 1.3;
        g.stroke();
      }
    }
  }
  return image;
}
function requestTile(z, x, y) {
  const key = [z, x, y].join("/");
  const existing = tileCache.get(key);
  if (existing && (!existing.retry || existing.retry > Date.now())) {
    tileCache.delete(key);
    tileCache.set(key, existing);
    return existing;
  }
  const entry = {};
  tileCache.set(key, entry);
  const url = tileTemplate
    .replace("{z}", z)
    .replace("{x}", x)
    .replace("{y}", y);
  fetch(url)
    .then(async (response) => {
      if (!response.ok) throw Error();
      entry.image = renderVectorTile(
        new Uint8Array(await response.arrayBuffer()),
        z,
      );
    })
    .catch(() => {
      entry.retry = Date.now() + 15000;
    })
    .finally(tilesChanged);
  while (tileCache.size > 128) tileCache.delete(tileCache.keys().next().value);
  return entry;
}
function worldPoint([lng, lat]) {
  return [
    (lng + 180) / 360,
    (1 -
      Math.asinh(Math.tan((Math.max(-85, Math.min(85, lat)) * Math.PI) / 180)) /
        Math.PI) /
      2,
  ];
}
function drawDetailedRegion(i, pins) {
  const province = provinces[i],
    boxes = province.polys.map((p) => bounds(p[0]));
  const [w, n] = worldPoint([
    Math.min(...boxes.map((b) => b[0])),
    Math.max(...boxes.map((b) => b[3])),
  ]);
  const [e, s] = worldPoint([
    Math.max(...boxes.map((b) => b[2])),
    Math.min(...boxes.map((b) => b[1])),
  ]);
  const midX = (w + e) / 2,
    midY = (s + n) / 2;
  const fit = Math.min((width - 48) / (e - w), (height - 85) / (s - n));
  const pixelScale = fit * camera.zoom;
  const project = (coords) => {
    const [x, y] = worldPoint(coords);
    return cameraPoint(
      width / 2 + (x - midX) * fit,
      height / 2 + (y - midY) * fit,
    );
  };
  const [ox, oy] = cameraPoint(width / 2 - midX * fit, height / 2 - midY * fit);
  const z = Math.max(0, Math.min(14, Math.round(Math.log2(pixelScale / 320))));
  const count = 2 ** z,
    size = pixelScale / count;
  const extent = (offset, limit) => [
    Math.max(0, Math.floor(-offset / size)),
    Math.min(count - 1, Math.floor((limit - offset) / size)),
  ];
  const [x0, x1] = extent(ox, width),
    [y0, y1] = extent(oy, height);
  let pending = false,
    failed = false;
  if (!tileTemplate) loadTileSource();
  if (tileTemplate)
    for (let y = y0; y <= y1; y++)
      for (let x = x0; x <= x1; x++) {
        const tile = requestTile(z, x, y);
        if (tile.image)
          ctx.drawImage(
            tile.image,
            ox + x * size,
            oy + y * size,
            size + 0.35,
            size + 0.35,
          );
        else if (tile.retry) failed = true;
        else pending = true;
      }
  paintProvince(province, project, "#55ce9820", "#82d6ba", 1.4);
  drawPins(pins, (p) => project([p.lng, p.lat]));
  const note =
    failed || (!tileTemplate && Number.isFinite(metadataRetry))
      ? " · Thiếu dữ liệu nền"
      : pending || !tileTemplate
        ? " · Đang tải bản đồ"
        : "";
  $("mapfoot").textContent =
    "© OpenStreetMap · OpenMapTiles · OpenFreeMap" + note;
}
