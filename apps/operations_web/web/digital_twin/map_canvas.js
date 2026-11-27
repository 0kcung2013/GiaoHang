function line(points, project, fill, stroke, lw = 1) {
  if (!points.length) return;
  ctx.beginPath();
  points.forEach((pt, i) => {
    const p = project(pt);
    i ? ctx.lineTo(...p) : ctx.moveTo(...p);
  });
  if (fill) {
    ctx.closePath();
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (stroke) {
    ctx.strokeStyle = stroke;
    ctx.lineWidth = lw;
    ctx.stroke();
  }
}
function circle(x, y, r, fill, stroke) {
  ctx.beginPath();
  ctx.arc(x, y, r, 0, Math.PI * 2);
  ctx.fillStyle = fill;
  ctx.fill();
  if (stroke) {
    ctx.strokeStyle = stroke;
    ctx.lineWidth = 1;
    ctx.stroke();
  }
}
function label(s, x, y, color, size = 12, align = "center") {
  ctx.font = "600 " + size + 'px "Segoe UI",Arial';
  ctx.textAlign = align;
  ctx.fillStyle = color;
  ctx.fillText(s, x, y);
}

function paintNationalMap(project) {
  for (const r of GEO.near) line(r, project, "#182b32", "#324047", 0.7);
  for (let x = 95; x < 121; x += 2)
    line(
      [
        [x, 4],
        [x, 29],
      ],
      project,
      null,
      "#31465160",
      0.7,
    );
  for (let y = 4; y < 30; y += 2)
    line(
      [
        [92, y],
        [121, y],
      ],
      project,
      null,
      "#31465160",
      0.7,
    );
  for (const r of GEO.land) line(r, project, "#265350", "#2b756b", 5);
  for (const p of provinces)
    paintProvince(p, project, "#285551", "#67968a", 0.7);
  for (const r of GEO.land) line(r, project, null, "#8bc6ae", 1.2);
  for (const [s, x, y] of [
    ["L À O", 102.7, 19.4],
    ["CAMPUCHIA", 103.85, 12.4],
    ["BIỂN ĐÔNG", 112, 15.2],
    ["TRUNG QUỐC", 108.3, 23.35],
  ])
    label(s, ...project([x, y]), "#69818a", 10);
}
