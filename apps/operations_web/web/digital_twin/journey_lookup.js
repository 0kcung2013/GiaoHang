"use strict";

function createJourneyLookup({ openJourney, formatTime }) {
  const search = document.getElementById("journeySearch");
  const filter = document.getElementById("journeyDriverFilter");
  const driverPanel = document.getElementById("journeyDrivers");
  const options = document.getElementById("journeyDriverOptions");
  const scopeLabel = document.getElementById("lookupScope");
  const count = document.getElementById("journeyCount");
  const results = document.getElementById("journeyResults");
  const empty = document.getElementById("journeyEmpty");
  const more = document.getElementById("journeyMore");
  const pageSize = 5;
  const statuses = {
    assigned: "Đã phân công",
    picking_up: "Đang lấy hàng",
    delivering: "Đang giao",
    risk_hold: "Tạm giữ",
    return_approved: "Đã duyệt hoàn",
    returning: "Đang hoàn hàng",
  };
  let orders = [];
  let drivers = new Map();
  let scope;
  let driverId = "";
  let selectedOrderId;
  let limit = pageSize;

  function element(tag, className, text) {
    const node = document.createElement(tag);
    node.className = className;
    node.textContent = text;
    return node;
  }

  function normalize(value) {
    return value.toUpperCase().replace(/[^A-Z0-9]/g, "");
  }

  function matchesSearch(order, query) {
    return normalize(order.code || order.id).includes(query);
  }

  function setFilterOpen(open) {
    driverPanel.hidden = !open;
    filter.setAttribute("aria-expanded", String(open));
  }

  function renderDriverOptions() {
    const focused = options.contains(document.activeElement)
      ? document.activeElement.value
      : null;
    filter.hidden = drivers.size === 0;
    filter.textContent = driverId
      ? "Tài xế " + driverId.slice(0, 8)
      : "Lọc theo tài xế";
    if (filter.hidden) setFilterOpen(false);
    options.replaceChildren();
    for (const [id, total] of [["", 0], ...drivers]) {
      const label = element("label", "journey-driver-option", "");
      const radio = document.createElement("input");
      radio.type = "radio";
      radio.name = "journey-driver";
      radio.value = id;
      radio.checked = id === driverId;
      label.append(
        radio,
        document.createTextNode(
          id ? "Tài xế " + id.slice(0, 8) + " · " + total + " đơn" : "Tất cả tài xế",
        ),
      );
      options.append(label);
      if (id === focused) radio.focus({ preventScroll: true });
    }
    if (focused !== null && focused !== "" && !drivers.has(focused)) {
      (filter.hidden ? search : filter).focus({ preventScroll: true });
    }
  }

  function orderRow(order) {
    const code = order.code || order.id;
    const waiting = !order.driver_id;
    const row = element("li", "journey-result", "");
    row.classList.toggle("is-selected", order.id === selectedOrderId);
    const content = element("div", "journey-result-content", "");
    const heading = element("div", "journey-result-heading", "");
    heading.append(
      element("strong", "journey-code", code),
      element(
        "span",
        waiting ? "journey-status waiting" : "journey-status",
        waiting ? "Chờ nhận" : (statuses[order.status] ?? "Đang xử lý"),
      ),
    );
    const created = Date.parse(order.created_at);
    const driver = waiting
      ? "Chưa có tài xế"
      : "Tài xế " + order.driver_id.slice(0, 8);
    content.append(
      heading,
      element(
        "small",
        "journey-meta",
        Number.isFinite(created) ? driver + " · Tạo lúc " + formatTime(created) : driver,
      ),
    );
    // An order waiting for reassignment may already have archived GPS.
    const action = element(
      "button",
      "journey-action",
      waiting ? "Tra lịch sử" : "Xem hành trình",
    );
    action.type = "button";
    action.dataset.orderId = order.id;
    action.setAttribute("aria-label", action.textContent + " đơn " + code);
    row.append(content, action);
    return row;
  }

  function renderResults() {
    const query = normalize(search.value);
    const filtered = orders.filter((order) =>
      (!driverId || order.driver_id === driverId) && matchesSearch(order, query),
    );
    const visible = filtered.slice(0, limit);
    const focused = results.contains(document.activeElement)
      ? document.activeElement.dataset.orderId
      : null;
    const showing = visible.length < filtered.length
      ? visible.length + "/" + filtered.length + " đơn"
      : filtered.length + " đơn";
    if (count.textContent !== showing) count.textContent = showing;
    results.replaceChildren(...visible.map(orderRow));
    more.hidden = visible.length === filtered.length;
    empty.hidden = filtered.length > 0;
    if (!empty.hidden) {
      empty.textContent = orders.length
        ? "Không có đơn khớp với tìm kiếm."
        : "Khu vực này chưa có đơn đang theo dõi.";
    }
    if (focused) {
      const action = [...results.querySelectorAll("button")].find(
        (button) => button.dataset.orderId === focused,
      );
      (action ?? search).focus({ preventScroll: true });
    }
  }

  search.addEventListener("input", () => {
    limit = pageSize;
    renderResults();
  });
  search.addEventListener("keydown", (event) => {
    if (event.key !== "Enter" || event.isComposing || !normalize(search.value)) {
      return;
    }
    const matches = results.querySelectorAll("button[data-order-id]");
    if (matches.length === 1 && more.hidden) openJourney(matches[0].dataset.orderId);
  });
  filter.addEventListener("click", () => setFilterOpen(driverPanel.hidden));
  options.addEventListener("change", (event) => {
    driverId = event.target.value;
    limit = pageSize;
    renderDriverOptions();
    renderResults();
  });
  driverPanel.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;
    setFilterOpen(false);
    filter.focus();
  });
  results.addEventListener("click", (event) => {
    const action = event.target.closest("button[data-order-id]");
    if (action) openJourney(action.dataset.orderId);
  });
  more.addEventListener("click", () => {
    const firstNewIndex = limit;
    limit += pageSize;
    renderResults();
    results.children[firstNewIndex]?.querySelector("button").focus();
  });

  return {
    update(scopedOrders, { region, selectedOrder, fromMap }) {
      if (scope !== region) {
        scope = region;
        scopeLabel.textContent = region;
        driverId = "";
        limit = pageSize;
        setFilterOpen(false);
      }
      selectedOrderId = selectedOrder;
      orders = [...scopedOrders].sort((a, b) =>
        Number(b.id === selectedOrder) - Number(a.id === selectedOrder) ||
        (Date.parse(b.created_at) || 0) - (Date.parse(a.created_at) || 0),
      );
      drivers = new Map();
      for (const order of orders) {
        if (order.driver_id) {
          drivers.set(order.driver_id, (drivers.get(order.driver_id) ?? 0) + 1);
        }
      }
      if (driverId && !drivers.has(driverId)) driverId = "";
      if (fromMap?.kind === "drivers") {
        driverId = drivers.has(fromMap.record.id) ? fromMap.record.id : "";
        search.value = "";
        limit = pageSize;
      }
      if (fromMap?.kind === "orders") {
        if (driverId !== fromMap.record.driver_id) driverId = "";
        if (!matchesSearch(fromMap.record, normalize(search.value))) search.value = "";
        limit = pageSize;
      }
      renderDriverOptions();
      renderResults();
    },
  };
}
