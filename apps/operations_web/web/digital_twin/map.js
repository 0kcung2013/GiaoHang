function draw() {
  if (!snapshot || !width || !height) return;
  syncCameraView();
  targets = [];
  ctx.clearRect(0, 0, width, height);
  ctx.fillStyle = "#0a1a24";
  ctx.fillRect(0, 0, width, height);
  if (region < 0) {
    const scale = Math.min((height - 50) / 15.9, (width - 80) / 10);
    const project = ([x, y]) =>
      cameraPoint(
        width * 0.49 + (x - 106.35) * scale * 0.97,
        height * 0.5 - (y - 15.95) * scale,
      );
    nationalProject = (x, y) => [
      106.35 + (basePoint(x, y)[0] - width * 0.49) / (scale * 0.97),
      15.95 - (basePoint(x, y)[1] - height * 0.5) / scale,
    ];
    paintNationalMap(project);
    const offsets = [
      [-14, -12],
      [15, 15],
      [16, 2],
      [16, -2],
      [14, -10],
      [-12, 22],
    ];
    for (const [i, c] of cities.entries()) {
      if (i >= 6) continue;
      const [x, y] = project([c.lon, c.lat]),
        [dx, dy] = offsets[i],
        val = stats(i)[layer === "drivers" ? "active" : "orders"];
      const a = dx < 0 ? "right" : "left",
        alignX = x + dx,
        bg = layer === "drivers" ? "#83e4cd" : "#ffad71";
      circle(x, y, 12, bg + "24");
      circle(x, y, 6, "#0f2529", bg);
      circle(x, y, 2.3, bg);
      const txt = c.name + " · " + fmt(val);
      ctx.font = '600 12px "Segoe UI",Arial';
      const w = ctx.measureText(txt).width + 10;
      const bx = a === "right" ? alignX - w : alignX;
      ctx.fillStyle = "#0a1a23ed";
      ctx.fillRect(bx, y + dy - 13, w, 18);
      label(txt, a === "right" ? alignX - 5 : alignX + 5, y + dy, bg, 12, a);
      targets.push({
        x,
        y,
        r: 14,
        box: [bx, y + dy - 13, w, 18],
        click: () => selectCity(i),
      });
    }
    const rows = layer === "drivers" ? snapshot.fleet : snapshot.orders;
    const outside = rows.filter(
      (row) => row.zone >= urbanCodes.length && hasPoint(row),
    );
    for (const row of outside) {
      const [x, y] = project([row.lng, row.lat]);
      circle(x, y, 3, layer === "drivers" ? "#83e4cd" : "#ffad71");
      targets.push({
        x,
        y,
        r: 8,
        click: () => {
          region = row.zone;
          cityDetail = false;
          selectMapRecord(row);
        },
      });
    }
  } else drawCity();
}
