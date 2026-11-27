"use strict";

function setupCityMap({ scene, canvas, pins, zoomIn, zoomOut, reset, selectCase }) {
  const city = GEO.cities.find((entry) => entry.name === "TP. Hồ Chí Minh");
  const context = canvas.getContext("2d");
  let records = [];
  let activeId;
  let zoom = 1;
  let markers = [];

  function draw() {
    const { width, height } = scene.getBoundingClientRect();
    if (!width || !height) return;
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    context.fillStyle = "#1d3035";
    context.fillRect(0, 0, width, height);

    const active = records.find(({ id }) => id === activeId);
    const [focusX, focusY] = active?.point ?? [0, 0];
    const base = Math.max(width / 1950, height / 1550);
    const scale = base * zoom;
    const project = ([x, y]) => [
      width / 2 + (x - focusX) * scale + focusX * base,
      height / 2 + (y - focusY) * scale + focusY * base,
    ];

    function trace(path, close = false) {
      const [first, ...rest] = path;
      if (!first) return;
      context.moveTo(...project(first));
      for (const point of rest) context.lineTo(...project(point));
      if (close) context.closePath();
    }

    context.fillStyle = "#263c41";
    context.beginPath();
    for (const [, polygon] of city.buildings) trace(polygon, true);
    context.fill();

    context.beginPath();
    for (const road of city.roads) trace(road);
    context.lineWidth = .85;
    context.strokeStyle = "#40535a";
    context.stroke();

    context.beginPath();
    for (const water of city.water) trace(water, true);
    context.fillStyle = "#122935";
    context.fill();
    context.lineWidth = .7;
    context.strokeStyle = "#2e4d58";
    context.stroke();

    if (active?.point) {
      const [x, y] = project(active.point);
      context.beginPath();
      context.arc(x, y, 32, 0, 2 * Math.PI);
      context.fillStyle = "#101a2038";
      context.fill();
      context.setLineDash([3, 5]);
      context.strokeStyle = "#a7bac1a0";
      context.stroke();
      context.setLineDash([]);
    }

    for (const { element, point } of markers) {
      const [x, y] = project(point);
      element.style.left = x + "px";
      element.style.top = y + "px";
      element.hidden = x < 18 || x > width - 18 || y < 18 || y > height - 18;
    }
  }

  function moveZoom(value) {
    zoom = Math.max(1, Math.min(2, value));
    zoomIn.disabled = zoom >= 2;
    zoomOut.disabled = zoom <= 1;
    draw();
  }

  zoomIn.addEventListener("click", () => moveZoom(zoom + .25));
  zoomOut.addEventListener("click", () => moveZoom(zoom - .25));
  reset.addEventListener("click", () => moveZoom(1));
  new ResizeObserver(draw).observe(scene);
  moveZoom(1);

  return function update(nextRecords, nextActiveId, tone, label) {
    const focusedId = pins.contains(document.activeElement) && document.activeElement.dataset.caseId;
    if (activeId !== nextActiveId) zoom = 1;
    records = nextRecords;
    activeId = nextActiveId;
    markers = records.filter(({ point }) => point).map((record) => {
      const element = document.createElement("button");
      element.type = "button";
      element.className = "map-pin " + tone(record);
      element.dataset.caseId = record.id;
      element.title = record.id + " · " + record.title + " · " + label(record);
      element.setAttribute("aria-label", element.title);
      element.setAttribute("aria-pressed", String(activeId === record.id));
      element.addEventListener("click", () => selectCase(record.id));
      return { element, point: record.point };
    });
    pins.replaceChildren(...markers.map(({ element }) => element));
    moveZoom(zoom);
    if (focusedId) markers.find(({ element }) => element.dataset.caseId === focusedId)?.element.focus({ preventScroll: true });
  };
}
