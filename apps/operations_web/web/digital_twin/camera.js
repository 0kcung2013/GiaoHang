const camera = { zoom: 1, x: 0, y: 0, view: null };
let ignoreMapClick = false;

function resetCamera() {
  camera.zoom = 1;
  camera.x = camera.y = 0;
}
function syncCameraView() {
  const view = region + "/" + cityDetail;
  if (view !== camera.view) {
    resetCamera();
    camera.view = view;
  }
  document.querySelector(".camera-controls").hidden = region === unknownZone;
}
function cameraPoint(x, y) {
  return [
    width / 2 + (x - width / 2) * camera.zoom + camera.x,
    height / 2 + (y - height / 2) * camera.zoom + camera.y,
  ];
}
function basePoint(x, y) {
  return [
    width / 2 + (x - width / 2 - camera.x) / camera.zoom,
    height / 2 + (y - height / 2 - camera.y) / camera.zoom,
  ];
}
function enableMapCamera(canvas) {
  let drag = null,
    frame = 0;
  const redraw = () => {
    if (!frame)
      frame = requestAnimationFrame(() => {
        frame = 0;
        draw();
      });
  };
  const zoom = (factor, x = width / 2, y = height / 2) => {
    const next = Math.max(
      0.5,
      Math.min(cityDetail ? 8192 : 16, camera.zoom * factor),
    );
    const ratio = next / camera.zoom;
    camera.x = (x - width / 2) * (1 - ratio) + camera.x * ratio;
    camera.y = (y - height / 2) * (1 - ratio) + camera.y * ratio;
    camera.zoom = next;
    redraw();
  };
  canvas.addEventListener(
    "wheel",
    (event) => {
      if (region === unknownZone) return;
      event.preventDefault();
      const rect = canvas.getBoundingClientRect();
      const unit =
        event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? height : 1;
      zoom(
        Math.exp(-Math.max(-300, Math.min(300, event.deltaY * unit)) * 0.002),
        event.clientX - rect.left,
        event.clientY - rect.top,
      );
    },
    { passive: false },
  );
  canvas.addEventListener("pointerdown", (e) => {
    if (e.button !== 0 || !e.isPrimary || region === unknownZone) return;
    ignoreMapClick = false;
    drag = { id: e.pointerId, x: e.clientX, y: e.clientY };
    canvas.setPointerCapture(e.pointerId);
  });
  canvas.addEventListener("pointermove", (e) => {
    if (drag?.id !== e.pointerId) return;
    const dx = e.clientX - drag.x,
      dy = e.clientY - drag.y;
    if (!ignoreMapClick && Math.hypot(dx, dy) < 4) return;
    ignoreMapClick = true;
    canvas.classList.add("dragging");
    camera.x += dx;
    camera.y += dy;
    drag.x = e.clientX;
    drag.y = e.clientY;
    redraw();
  });
  canvas.addEventListener("lostpointercapture", () => {
    drag = null;
    canvas.classList.remove("dragging");
  });
  const reset = () => {
    resetCamera();
    redraw();
  };
  $("zoomIn").onclick = () => zoom(1.4);
  $("zoomOut").onclick = () => zoom(1 / 1.4);
  $("resetMap").onclick = reset;
  canvas.addEventListener("keydown", (e) => {
    if (region === unknownZone) return;
    switch (e.key) {
      case "+":
      case "=":
        zoom(1.4);
        break;
      case "-":
        zoom(1 / 1.4);
        break;
      case "Home":
        reset();
        break;
      case "ArrowLeft":
        camera.x += 60;
        break;
      case "ArrowRight":
        camera.x -= 60;
        break;
      case "ArrowUp":
        camera.y += 60;
        break;
      case "ArrowDown":
        camera.y -= 60;
        break;
      default:
        return;
    }
    e.preventDefault();
    redraw();
  });
}
