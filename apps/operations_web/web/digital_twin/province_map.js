const polygonBounds = new WeakMap();
function bounds(ring) {
  if (!polygonBounds.has(ring)) {
    const box = [Infinity, Infinity, -Infinity, -Infinity];
    for (const [x, y] of ring) {
      box[0] = Math.min(box[0], x);
      box[1] = Math.min(box[1], y);
      box[2] = Math.max(box[2], x);
      box[3] = Math.max(box[3], y);
    }
    polygonBounds.set(ring, box);
  }
  return polygonBounds.get(ring);
}
function contains(ring, x, y) {
  const [west, south, east, north] = bounds(ring);
  if (x < west || x > east || y < south || y > north) return false;
  let inside = false;
  for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    const [ax, ay] = ring[i],
      [bx, by] = ring[j];
    if (ay > y !== by > y && x < ((bx - ax) * (y - ay)) / (by - ay) + ax)
      inside = !inside;
  }
  return inside;
}
function provinceAt(lng, lat) {
  return provinces.findIndex((p) =>
    p.polys.some(
      ([outer, ...holes]) =>
        contains(outer, lng, lat) && !holes.some((h) => contains(h, lng, lat)),
    ),
  );
}
function paintProvince(p, project, fill, stroke, lw) {
  for (const rings of p.polys) {
    const [w, s, e, n] = bounds(rings[0]);
    const [left, top] = project([w, n]),
      [right, bottom] = project([e, s]);
    if (right < 0 || left > width || bottom < 0 || top > height) continue;
    ctx.beginPath();
    for (const ring of rings) {
      ring.forEach((point, i) =>
        i ? ctx.lineTo(...project(point)) : ctx.moveTo(...project(point)),
      );
      ctx.closePath();
    }
    ctx.fillStyle = fill;
    ctx.fill("evenodd");
    ctx.lineWidth = lw;
    ctx.strokeStyle = stroke;
    ctx.stroke();
  }
}
function drawProvince(i, pins) {
  const p = provinces[i];
  const boxes = p.polys.map((poly) => bounds(poly[0]));
  const w = Math.min(...boxes.map((b) => b[0])),
    e = Math.max(...boxes.map((b) => b[2]));
  const s = Math.min(...boxes.map((b) => b[1])),
    n = Math.max(...boxes.map((b) => b[3]));
  const cos = Math.cos(((n + s) * Math.PI) / 360);
  const scale = Math.min(
    Math.max(1, width - 70) / ((e - w) * cos),
    Math.max(1, height - 106) / (n - s),
  );
  const project = ([x, y]) =>
    cameraPoint(
      width / 2 + (x - (e + w) / 2) * scale * cos,
      height / 2 + ((s + n) / 2 - y) * scale,
    );
  for (const r of GEO.near) line(r, project, "#182b32", "#324047", 0.7);
  for (const other of provinces)
    if (other !== p) paintProvince(other, project, "#20373b", "#40565b", 0.8);
  paintProvince(p, project, "#215951", "#8ce4c6", 1.8);
  for (const other of provinces) {
    if (other === p) continue;
    const [a, b, c, d] = bounds(other.polys[0][0]);
    const [x, y] = project([(a + c) / 2, (b + d) / 2]);
    if (x > 42 && x < width - 42 && y > 45 && y < height - 48)
      label(other.name, x, y, "#8ba2a5", 10);
  }
  drawPins(pins, (row) => project([row.lng, row.lat]));
}
