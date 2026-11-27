function renderInsights(s, flow) {
  const metrics = [
    ["Tài xế hoạt động", s.active, fmt(s.busy) + " đang giữ đơn", "fleet"],
    ["Sẵn sàng nhận đơn", s.ready, "GPS trong 3 phút gần nhất", "ready"],
    ["Đơn đang xử lý", s.orders, fmt(s.orders - s.waiting) + " có tài xế", "orders"],
    ["Đơn chờ nhận", s.waiting, "Chưa có tài xế", "pending"],
  ];
  $("metrics").replaceChildren(
    ...metrics.map(([name, value, note, kind]) => {
      const tile = make("article", "");
      tile.className = "metric " + kind;
      tile.append(
        make("span", name),
        make("strong", fmt(value)),
        make("small", note),
      );
      return tile;
    }),
  );
  const teal = "#72dfbf",
    blue = "#7ab4ff";
  const buckets = Array.from({ length: 6 }, (_, i) => {
    const start = now - (6 - i) * 300000,
      end = start + 300000;
    const events = flow.filter(
      (e) => Date.parse(e.at) > start && Date.parse(e.at) <= end,
    );
    return {
      first: start,
      end,
      arrivals: events.filter((e) => e.kind === "new").length,
      assigned: events.filter((e) => e.kind === "accepted").length,
    };
  });
  const max = Math.max(1, ...buckets.flatMap((b) => [b.arrivals, b.assigned]));
  $("flowChart").innerHTML = buckets
    .map((b) => {
      const col = (v, color) =>
        '<span class="col" style="height:' +
        Math.round((v / max) * 82) +
        "px;background:" +
        color +
        '"><b>' +
        v +
        "</b></span>";
      return (
        '<div class="bucket" title="' +
        (time(b.first) +
          "–" +
          time(b.end) +
          " · " +
          b.arrivals +
          " đơn mới, " +
          b.assigned +
          " được nhận") +
        '"><div class="pair">' +
        (col(b.arrivals, blue) + col(b.assigned, teal)) +
        "</div><time>" +
        time(b.end) +
        "</time></div>"
      );
    })
    .join("");
  const totalIn = buckets.reduce((a, b) => a + b.arrivals, 0),
    totalOut = buckets.reduce((a, b) => a + b.assigned, 0);
  $("flowSummary").textContent =
    "30 phút qua · " +
    fmt(totalIn) +
    " đơn mới / " +
    fmt(totalOut) +
    " được nhận";
}
