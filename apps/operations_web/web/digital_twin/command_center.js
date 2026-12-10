"use strict";

(function () {
  const $ = (id) => document.getElementById(id);
  const fmt = (n) => Number(n || 0).toLocaleString("vi-VN");
  const vnTime = new Intl.DateTimeFormat("vi-VN", {
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    hour12: false,
    timeZone: "Asia/Ho_Chi_Minh",
  });
  const vnShortTime = new Intl.DateTimeFormat("vi-VN", {
    day: "2-digit",
    month: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
    timeZone: "Asia/Ho_Chi_Minh",
  });
  const vnDate = new Intl.DateTimeFormat("vi-VN", {
    weekday: "long",
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    timeZone: "Asia/Ho_Chi_Minh",
  });

  const RANGE_LABELS = {
    today: "Hôm nay",
    "7d": "7 ngày gần nhất",
    "30d": "30 ngày gần nhất",
    all: "Toàn bộ",
  };

  const STATUS_META = {
    pending: { label: "Chờ xác nhận", tone: "tone-cyan", group: "waiting_pickup" },
    confirmed: { label: "Chờ tài xế", tone: "tone-cyan", group: "waiting_pickup" },
    assigned: { label: "Đã phân công", tone: "tone-amber", group: "in_progress" },
    picking_up: { label: "Đang lấy hàng", tone: "tone-amber", group: "in_progress" },
    delivering: { label: "Đang giao", tone: "tone-amber", group: "in_progress" },
    risk_hold: { label: "Tạm giữ sự cố", tone: "tone-red", group: "in_progress" },
    return_approved: { label: "Duyệt hoàn", tone: "tone-amber", group: "in_progress" },
    returning: { label: "Đang hoàn", tone: "tone-amber", group: "in_progress" },
    delivered: { label: "Đã giao", tone: "tone-emerald", group: "delivered" },
    cancelled: { label: "Đã huỷ", tone: "tone-slate", group: "cancelled_returned" },
    returned: { label: "Đã hoàn", tone: "tone-slate", group: "cancelled_returned" },
    open: { label: "Hồ sơ mở", tone: "tone-amber", group: "ticket" },
    in_progress: { label: "Đang xử lý", tone: "tone-cyan", group: "ticket" },
    waiting_customer: { label: "Chờ phản hồi", tone: "tone-amber", group: "ticket" },
    waiting_admin: { label: "Chờ Admin", tone: "tone-red", group: "ticket" },
    resolved: { label: "Đã xử lý", tone: "tone-emerald", group: "delivered" },
    closed: { label: "Đã đóng", tone: "tone-slate", group: "cancelled_returned" },
    investigating: { label: "Đang xác minh", tone: "tone-amber", group: "ticket" },
    action_required: { label: "Cần can thiệp", tone: "tone-red", group: "ticket" },
    dismissed: { label: "Đã bỏ qua", tone: "tone-slate", group: "cancelled_returned" },
  };

  const ALERT_TAG = {
    monitoring_gps: { tag: "Mất GPS / Chậm đi", tone: "tone-red" },
    ticket_sla_overdue: { tag: "Quá hạn SLA", tone: "tone-red" },
    risk_high_critical: { tag: "Rủi ro cao", tone: "tone-red" },
    order_expiring: { tag: "Chờ tài xế", tone: "tone-amber" },
    auto_monitoring: { tag: "Giám sát tự động", tone: "tone-cyan" },
  };

  let snapshot = null;
  let currentRange = "all";
  let currentMacro = "all";
  let donutMode = "risk";
  let selectedZone = -1;
  let selectedHexStatus = null;
  let activeDrawerItem = null;
  let activeCluster = null;
  let taggedOrders = [];
  let taggedDrivers = [];
  let taggedTickets = [];

  function mapRecordToDrawerItem(layerKind, item) {
    return {
      kind:
        layerKind === "tickets"
          ? "ticket"
          : layerKind === "drivers"
            ? "driver"
            : "order",
      id: item.id,
      order_id: item.order_id || (layerKind === "orders" ? item.id : null),
      code:
        item.code ||
        (layerKind === "tickets"
          ? "HS-" + String(item.id || "").slice(0, 6).toUpperCase()
          : "—"),
      at: item.created_at || item.gps_at,
      zone: item.zone,
      status:
        item.status ||
        (item.busy ? "delivering" : item.ready ? "ready" : "online"),
      driver_code: item.driver_code || (layerKind === "drivers" ? item.code : null),
      sla_due_at: item.due_at || null,
      sla_overdue: Boolean(item.late || item.overdue),
      title:
        item.subject ||
        (layerKind === "drivers"
          ? (item.vehicle_type || "Xe máy") +
            " · " +
            (item.busy ? "Đang giao" : item.ready ? "Sẵn sàng" : "Online")
          : charts.cargoLabel(item.item_category)) ||
        "Bản ghi vận hành",
    };
  }

  const charts = createCommandCenterCharts();
  const orderDrawer = createCommandCenterOrderDrawer({
    fmt,
    vnShortTime,
    statusMeta: STATUS_META,
    cargoLabel: (cat) => charts.cargoLabel(cat),
  });
  const orderDetailCache = new Map();
  const search = createCommandCenterSearch({
    fmt,
    vnShortTime,
    statusMeta: STATUS_META,
    getState: () => ({
      orders: taggedOrders,
      tickets: taggedTickets,
      drivers: taggedDrivers,
    }),
    onQueryChange: () => {
      renderFeed();
      renderAlerts();
    },
    onRequestRemote: (q) => {
      if (parent !== window) post("search_orders", { query: q });
    },
    onSelectProvince: (zoneIdx) => selectZone(zoneIdx),
    onSelectRecord: (layerKind, rawItem) => {
      const tagged = rawItem.zone != null ? rawItem : tagPoint(rawItem);
      if (hasPoint(tagged)) {
        map.zoomToPoints([tagged]);
      }
      openDrawer(mapRecordToDrawerItem(layerKind, tagged));
    },
  });
  const map = createCommandCenterMap({
    statusLabel: (s) => STATUS_META[s]?.label || s,
    onSelectZone: (zoneIdx) => selectZone(zoneIdx),
    onSelectItem: (layerKind, item) => {
      openDrawer(mapRecordToDrawerItem(layerKind, item));
    },
    onSelectCluster: (layerKind, items) => {
      openClusterDrawer(layerKind, items);
    },
  });

  function syncMacroButtons(nextMacro) {
    currentMacro = nextMacro || "all";
    $("macroRegionFilter").querySelectorAll("[data-macro]").forEach((b) => {
      const active = b.dataset.macro === currentMacro;
      b.classList.toggle("is-active", active);
      b.setAttribute("aria-pressed", String(active));
    });
  }

  function renderProvinceSelect() {
    const select = $("provinceSelect");
    if (!select) return;
    const counts = new Map();
    for (const o of taggedOrders) {
      counts.set(o.zone, (counts.get(o.zone) || 0) + 1);
    }

    const groups = [
      { key: "north", label: "Miền Bắc", items: [] },
      { key: "central", label: "Miền Trung", items: [] },
      { key: "south", label: "Miền Nam", items: [] },
    ];
    const groupByKey = new Map(groups.map((g) => [g.key, g]));

    for (let i = 0; i < provinces.length; i++) {
      const regionKey = map.getMacroOfCode(provinces[i].code);
      const group = groupByKey.get(regionKey) || groups[2];
      group.items.push({
        zone: i,
        name: cities[i]?.name || provinces[i].name,
        count: counts.get(i) || 0,
      });
    }

    const frag = document.createDocumentFragment();
    const allOpt = document.createElement("option");
    allOpt.value = "-1";
    allOpt.textContent = "Tất cả 34 tỉnh/thành";
    frag.append(allOpt);

    for (const group of groups) {
      group.items.sort((a, b) => a.name.localeCompare(b.name, "vi"));
      const optgroup = document.createElement("optgroup");
      optgroup.label = group.label + " (" + group.items.length + ")";
      for (const item of group.items) {
        const opt = document.createElement("option");
        opt.value = String(item.zone);
        opt.textContent = item.count > 0 ? item.name + " (" + fmt(item.count) + ")" : item.name;
        optgroup.append(opt);
      }
      frag.append(optgroup);
    }

    const extraGroup = document.createElement("optgroup");
    extraGroup.label = "Nhóm tọa độ khác";
    for (const extraZone of [unknownZone, outsideZone]) {
      const count = counts.get(extraZone) || 0;
      const opt = document.createElement("option");
      opt.value = String(extraZone);
      const name = cities[extraZone]?.name || "Chưa có tọa độ";
      opt.textContent = count > 0 ? name + " (" + fmt(count) + ")" : name;
      extraGroup.append(opt);
    }
    frag.append(extraGroup);

    select.replaceChildren(frag);
    select.value = String(selectedZone);
    select.classList.toggle("is-active", selectedZone >= 0);
  }

  function renderMapSelectionBadge() {
    const badge = $("mapSelectionBadge");
    if (!badge) return;
    if (selectedZone < 0) {
      badge.hidden = true;
      return;
    }
    const oCount = taggedOrders.filter((o) => o.zone === selectedZone).length;
    const dCount = taggedDrivers.filter((d) => d.zone === selectedZone).length;
    const tCount = taggedTickets.filter((t) => t.zone === selectedZone).length;
    const name = cities[selectedZone]?.name || "Chưa có tọa độ";
    const isolatedNote =
      selectedZone < outsideZone ? " · Địa giới độc lập (ẩn 33 tỉnh)" : "";
    $("mapSelectionText").textContent =
      name +
      " · " +
      fmt(oCount) +
      " đơn · " +
      fmt(dCount) +
      " TX · " +
      fmt(tCount) +
      " CSKH" +
      isolatedNote;
    badge.hidden = false;
  }

  function selectZone(zoneIdx) {
    const normalized = Number.isInteger(zoneIdx) && zoneIdx >= 0 && zoneIdx <= unknownZone ? zoneIdx : -1;
    if (
      normalized >= 0 &&
      normalized < outsideZone &&
      currentMacro !== "all" &&
      map.getMacroOfCode(provinces[normalized].code) !== currentMacro
    ) {
      syncMacroButtons("all");
      map.setMacro("all", { preserveCamera: true });
    }
    selectedZone = normalized;
    map.setSelectedZone(selectedZone);
    renderRegionalViews();
  }

  function post(type, extra = {}) {
    if (parent !== window) {
      parent.postMessage(
        JSON.stringify({ channel: "gh-twin", type, ...extra }),
        location.origin,
      );
    }
  }

  function setLoading(loading) {
    $("ccApp").classList.toggle("is-loading", loading);
  }

  function setRealtimeState(state, message) {
    const badge = $("realtimeBadge");
    const text = $("realtimeStatusText");
    const banner = $("connectionBanner");
    const offline = state === "disconnected" || state === "error";
    badge.classList.toggle("is-offline", offline);
    text.textContent =
      state === "connected"
        ? "Realtime · Đã kết nối"
        : state === "connecting"
          ? "Realtime · Đang kết nối"
          : "Mất kết nối";
    banner.hidden = !offline;
    if (message) $("connectionBannerText").textContent = message;
  }

  function tickClock() {
    const now = new Date();
    $("liveClock").textContent = vnTime.format(now);
    $("liveDate").textContent = vnDate.format(now) + " · GMT+7";
  }
  tickClock();
  setInterval(tickClock, 1000);

  function tagPoint(row) {
    return { ...row, zone: zone({ lat: row.lat, lng: row.lng }) };
  }

  function computeScopedBundle(zoneIdx) {
    const orders = taggedOrders.filter((o) => o.zone === zoneIdx);
    const drivers = taggedDrivers.filter((d) => d.zone === zoneIdx);
    const tickets = taggedTickets.filter((t) => t.zone === zoneIdx);
    const zoneName = cities[zoneIdx]?.name || "Tỉnh đang chọn";

    let delivered = 0,
      waiting = 0,
      inProgress = 0,
      cancelled = 0,
      late = 0;
    const hourlyOrders = new Array(24).fill(0);
    const hourlyTickets = new Array(24).fill(0);
    const cargoMap = new Map();
    const statusMap = new Map();

    const vnHourOf = (iso) => {
      if (!iso) return null;
      const ms = Date.parse(iso);
      if (Number.isNaN(ms)) return null;
      return new Date(ms + 7 * 3600 * 1000).getUTCHours();
    };

    for (const o of orders) {
      if (o.late) late++;
      const grp = STATUS_META[o.status]?.group || "in_progress";
      if (grp === "delivered") delivered++;
      else if (grp === "waiting_pickup") waiting++;
      else if (grp === "cancelled_returned") cancelled++;
      else inProgress++;

      statusMap.set(grp, (statusMap.get(grp) || 0) + 1);
      const hr = vnHourOf(o.created_at);
      if (hr != null) hourlyOrders[hr]++;
      const cat = o.item_category || "unclassified";
      cargoMap.set(cat, (cargoMap.get(cat) || 0) + 1);
    }

    let readyDrivers = 0,
      busyDrivers = 0;
    const vehicleMap = new Map();
    for (const d of drivers) {
      if (d.ready) readyDrivers++;
      if (d.busy) busyDrivers++;
      const v = d.vehicle_type || "Xe máy";
      vehicleMap.set(v, (vehicleMap.get(v) || 0) + 1);
    }

    let overdueTickets = 0;
    const riskMap = new Map();
    for (const t of tickets) {
      if (t.overdue) overdueTickets++;
      const hr = vnHourOf(t.created_at);
      if (hr != null) hourlyTickets[hr]++;
      const pri = t.priority || (t.overdue ? "high" : "normal");
      riskMap.set(pri, (riskMap.get(pri) || 0) + 1);
    }

    const toSortedList = (m) =>
      [...m.entries()]
        .map(([key, count]) => ({ key, count }))
        .sort((a, b) => b.count - a.count);

    const terminal = delivered + cancelled;
    const successPct = terminal > 0 ? (delivered * 100) / terminal : null;
    const onTimePct =
      orders.length > 0
        ? (Math.max(0, orders.length - late) * 100) / orders.length
        : null;
    const fleetPct =
      drivers.length > 0 ? (readyDrivers * 100) / drivers.length : null;
    const slaPct =
      tickets.length > 0
        ? (Math.max(0, tickets.length - overdueTickets) * 100) / tickets.length
        : 100;

    return {
      zoneName,
      ordersCount: orders.length,
      driversCount: drivers.length,
      readyDrivers,
      busyDrivers,
      ticketsCount: tickets.length,
      overdueTickets,
      kpis: {
        total_orders: orders.length,
        live_open_human_tickets: tickets.length,
        live_overdue_human_tickets: overdueTickets,
        open_auto_tickets: 0,
        terminal_orders: terminal,
        delivered_count: delivered,
        success_rate_pct: successPct,
        delivered_late_count: late,
        active_overdue_orders: 0,
        delivered_with_deadline: orders.length,
      },
      onTimePct,
      fleetPct,
      slaPct,
      statusCounts: {
        waiting_pickup: waiting,
        in_progress: inProgress,
        delivered,
        late,
        cancelled_returned: cancelled,
      },
      hourly: Array.from({ length: 24 }, (_, hour) => ({
        hour,
        orders: hourlyOrders[hour],
        human_tickets: hourlyTickets[hour],
      })),
      donuts: {
        risk_categories: toSortedList(riskMap),
        payments: toSortedList(statusMap),
        vehicles: toSortedList(vehicleMap),
      },
      topCargo: toSortedList(cargoMap).slice(0, 5),
      points: [...orders, ...drivers, ...tickets],
    };
  }

  function renderKpis(kpis, extra = {}) {
    const total = kpis?.total_orders ?? 0;
    $("kpiTotalOrders").textContent = fmt(total);
    $("kpiTotalOrdersSub").textContent =
      extra.scopeSub || "Kỳ: " + (RANGE_LABELS[currentRange] || currentRange);

    if ($("kpiActiveDrivers")) {
      $("kpiActiveDrivers").textContent =
        extra.activeDrivers == null ? "—" : fmt(extra.activeDrivers);
      $("kpiActiveDriversSub").textContent =
        extra.driversSub || "GPS hợp lệ ≤ 3 phút";
    }

    const openHuman = kpis?.live_open_human_tickets ?? kpis?.open_human_tickets ?? 0;
    const overdueHuman =
      kpis?.live_overdue_human_tickets ?? kpis?.overdue_human_tickets ?? 0;
    const openAuto = kpis?.open_auto_tickets ?? 0;
    $("kpiOpenTickets").textContent = fmt(openHuman);
    $("kpiOverdueTicketsSub").textContent =
      "Quá hạn SLA: " + fmt(overdueHuman) +
      (openAuto > 0 ? " · Tự động: " + fmt(openAuto) : "");

    const terminal = kpis?.terminal_orders ?? 0;
    const delivered = kpis?.delivered_count ?? 0;
    if (terminal > 0 && kpis?.success_rate_pct != null) {
      $("kpiSuccessRate").textContent =
        Number(kpis.success_rate_pct).toLocaleString("vi-VN", {
          minimumFractionDigits: 1,
          maximumFractionDigits: 1,
        }) + "%";
      $("kpiSuccessSample").textContent =
        fmt(delivered) + "/" + fmt(terminal) + " đơn kết thúc";
    } else {
      $("kpiSuccessRate").textContent = "—";
      $("kpiSuccessSample").textContent = "Chưa có dữ liệu trong kỳ này";
    }

    const lateCount =
      (kpis?.delivered_late_count ?? 0) + (kpis?.active_overdue_orders ?? 0);
    const deadlineSample = kpis?.delivered_with_deadline ?? 0;

    if ($("kpiOnTimeRate")) {
      const onTimePct =
        extra.onTimePct != null
          ? extra.onTimePct
          : total > 0
            ? (Math.max(0, total - lateCount) * 100) / total
            : null;
      $("kpiOnTimeRate").textContent =
        onTimePct == null
          ? "—"
          : onTimePct.toLocaleString("vi-VN", {
              minimumFractionDigits: 1,
              maximumFractionDigits: 1,
            }) + "%";
      $("kpiOnTimeSample").textContent =
        total > 0
          ? fmt(Math.max(0, total - lateCount)) + "/" + fmt(total) + " đúng hạn"
          : "Chưa có đơn trong kỳ";
    }

    $("kpiLateOrders").textContent = fmt(lateCount);
    $("kpiLateSample").textContent =
      deadlineSample > 0
        ? fmt(kpis.delivered_late_count ?? 0) + "/" + fmt(deadlineSample) +
          " đơn giao có hạn · Quá hạn SLA: " + fmt(overdueHuman)
        : "Chưa có đơn có hạn giao · Quá hạn SLA: " + fmt(overdueHuman);
  }

  function renderOverview(ov, scoped = null) {
    if (scoped) {
      if ($("ovPanelTitle")) $("ovPanelTitle").textContent = "Đội xe & Nguồn lực tỉnh";
      if ($("ovPanelMeta")) $("ovPanelMeta").textContent = scoped.zoneName;
      $("ovApprovedDrivers").textContent = fmt(scoped.driversCount);
      if ($("ovApprovedDriversLabel")) $("ovApprovedDriversLabel").textContent = "Tài xế phát GPS";
      $("ovBusinessCustomers").textContent = fmt(scoped.readyDrivers);
      if ($("ovBusinessCustomersLabel")) $("ovBusinessCustomersLabel").textContent = "Sẵn sàng nhận";
      $("ovSupportStaff").textContent = fmt(scoped.busyDrivers);
      if ($("ovSupportStaffLabel")) $("ovSupportStaffLabel").textContent = "Đang giữ đơn";
      return;
    }
    if ($("ovPanelTitle")) $("ovPanelTitle").textContent = "Tổng quan nguồn lực";
    if ($("ovPanelMeta")) $("ovPanelMeta").textContent = "Hiện hành";
    $("ovApprovedDrivers").textContent = fmt(ov?.approved_drivers ?? 0);
    if ($("ovApprovedDriversLabel")) $("ovApprovedDriversLabel").textContent = "Tài xế đã duyệt";
    $("ovBusinessCustomers").textContent = fmt(ov?.business_customers ?? 0);
    if ($("ovBusinessCustomersLabel")) $("ovBusinessCustomersLabel").textContent = "Doanh nghiệp";
    $("ovSupportStaff").textContent = fmt(ov?.support_staff ?? 0);
    if ($("ovSupportStaffLabel")) $("ovSupportStaffLabel").textContent = "Nhân sự CSKH";
  }

  function renderHexStatuses(sc) {
    $("hexWaiting").textContent = fmt(sc?.waiting_pickup ?? 0);
    $("hexInProgress").textContent = fmt(sc?.in_progress ?? 0);
    $("hexDelivered").textContent = fmt(sc?.delivered ?? 0);
    $("hexLate").textContent = fmt(sc?.late ?? 0);
    $("hexCancelledReturned").textContent = fmt(sc?.cancelled_returned ?? 0);
  }

  function renderReviews(rev) {
    const total = rev?.total_reviews ?? 0;
    $("reviewAvgRating").textContent =
      total > 0 && rev?.avg_rating != null
        ? Number(rev.avg_rating).toLocaleString("vi-VN", {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2,
          }) + "★"
        : "—";
    $("reviewCountLabel").textContent =
      total > 0
        ? "Đánh giá giao hàng TB (" + fmt(total) + " lượt)"
        : "Chưa có đánh giá trong kỳ này";
    $("reviewPendingCases").textContent = fmt(rev?.pending_review_cases ?? 0);
  }

  function renderTopRegions(scoped = null) {
    const list = $("topRegionsList");
    const empty = $("topRegionsEmpty");
    $("btnClearRegion").hidden = selectedZone < 0;

    if (scoped && selectedZone >= 0 && selectedZone < outsideZone) {
      if ($("topRegionsTitle")) {
        $("topRegionsTitle").textContent = "Mật độ cụm · " + scoped.zoneName;
      }
      const cGeo = GEO.cities[selectedZone];
      const cLng = cGeo ? cGeo.lon : 106.7;
      const cLat = cGeo ? cGeo.lat : 10.8;
      const subBuckets = new Map();
      for (const p of scoped.points) {
        if (!hasPoint(p)) continue;
        const dLng = p.lng - cLng;
        const dLat = p.lat - cLat;
        const key =
          dLng * dLng + dLat * dLat <= 0.014
            ? "Vùng lõi trung tâm"
            : dLat >= 0
              ? dLng >= 0
                ? "Cụm Đông Bắc"
                : "Cụm Tây Bắc"
              : dLng >= 0
                ? "Cụm Đông Nam"
                : "Cụm Tây Nam";
        subBuckets.set(key, (subBuckets.get(key) || 0) + 1);
      }
      const subRows = [...subBuckets.entries()]
        .map(([name, count]) => ({ name, count }))
        .sort((a, b) => b.count - a.count);

      if (!subRows.length) {
        list.replaceChildren();
        list.hidden = true;
        empty.hidden = false;
        return;
      }
      list.hidden = false;
      empty.hidden = true;
      const maxSub = Math.max(1, ...subRows.map((r) => r.count));
      list.replaceChildren(
        ...subRows.map((row, idx) => {
          const li = document.createElement("li");
          const btn = document.createElement("button");
          btn.type = "button";
          btn.className = "cc-rank-item" + (idx === 0 ? " is-rank-1" : idx === 1 ? " is-rank-2" : "");
          btn.onclick = () => map.resetView();
          const badge = document.createElement("span");
          badge.className = "cc-rank-badge";
          badge.textContent = "C" + (idx + 1);
          const body = document.createElement("div");
          body.className = "cc-rank-body";
          const name = document.createElement("span");
          name.className = "cc-rank-name";
          name.textContent = row.name;
          const track = document.createElement("div");
          track.className = "cc-rank-track";
          const fill = document.createElement("span");
          fill.className = "cc-rank-fill";
          fill.style.width = Math.max(8, Math.round((row.count / maxSub) * 100)) + "%";
          track.append(fill);
          body.append(name, track);
          const val = document.createElement("span");
          val.className = "cc-rank-count";
          val.textContent = fmt(row.count);
          btn.append(badge, body, val);
          li.append(btn);
          return li;
        }),
      );
      return;
    }

    if ($("topRegionsTitle")) $("topRegionsTitle").textContent = "Top khu vực";
    const counts = new Map();
    for (const o of taggedOrders) {
      counts.set(o.zone, (counts.get(o.zone) || 0) + 1);
    }
    const rows = [...counts.entries()]
      .map(([z, count]) => ({
        zone: z,
        name: cities[z]?.name || "Chưa có tọa độ",
        count,
        isUnknown: z >= outsideZone,
      }))
      .sort((a, b) => Number(a.isUnknown) - Number(b.isUnknown) || b.count - a.count)
      .slice(0, 10);

    if (!rows.length) {
      list.replaceChildren();
      list.hidden = true;
      empty.hidden = false;
      return;
    }

    list.hidden = false;
    empty.hidden = true;
    const max = Math.max(1, ...rows.map((r) => r.count));

    list.replaceChildren(
      ...rows.map((row, idx) => {
        const li = document.createElement("li");
        const btn = document.createElement("button");
        btn.type = "button";
        btn.className =
          "cc-rank-item" +
          (row.isUnknown
            ? " is-unknown"
            : idx === 0
              ? " is-rank-1"
              : idx === 1
                ? " is-rank-2"
                : idx === 2
                  ? " is-rank-3"
                  : "");
        btn.setAttribute("aria-pressed", String(selectedZone === row.zone));
        btn.onclick = () => selectZone(selectedZone === row.zone ? -1 : row.zone);

        const badge = document.createElement("span");
        badge.className = "cc-rank-badge";
        badge.textContent = row.isUnknown ? "N/A" : "NO." + (idx + 1);

        const body = document.createElement("div");
        body.className = "cc-rank-body";
        const name = document.createElement("span");
        name.className = "cc-rank-name";
        name.textContent = row.name;
        const track = document.createElement("div");
        track.className = "cc-rank-track";
        const fill = document.createElement("span");
        fill.className = "cc-rank-fill";
        fill.style.width = Math.max(6, Math.round((row.count / max) * 100)) + "%";
        track.append(fill);
        body.append(name, track);

        const val = document.createElement("span");
        val.className = "cc-rank-count";
        val.textContent = fmt(row.count);

        btn.append(badge, body, val);
        li.append(btn);
        return li;
      }),
    );
  }

  function matchesHexFilter(item) {
    if (!selectedHexStatus) return true;
    if (selectedHexStatus === "late") return Boolean(item.sla_overdue);
    const meta = STATUS_META[item.status];
    return meta?.group === selectedHexStatus;
  }

  function renderFeed() {
    const raw = Array.isArray(snapshot?.realtime_feed) ? snapshot.realtime_feed : [];
    const rows = raw
      .map(tagPoint)
      .filter(
        (r) =>
          (selectedZone < 0 || r.zone === selectedZone) &&
          matchesHexFilter(r) &&
          search.matchesRow(r),
      );

    const body = $("realtimeFeedBody");
    const tableWrap = $("feedTableWrap");
    const empty = $("feedEmpty");

    if (!rows.length) {
      body.replaceChildren();
      tableWrap.hidden = true;
      empty.hidden = false;
      return;
    }

    tableWrap.hidden = false;
    empty.hidden = true;
    body.replaceChildren(
      ...rows.map((row) => {
        const tr = document.createElement("tr");
        if (activeDrawerItem && activeDrawerItem.id === row.id) {
          tr.className = "is-selected";
        }
        tr.onclick = () => openDrawer(row);

        const meta = STATUS_META[row.status] || {
          label: row.status || "—",
          tone: "tone-cyan",
        };
        const tdCode = document.createElement("td");
        tdCode.className = "mono";
        tdCode.textContent =
          row.code || (row.kind === "ticket" ? "HS-" + String(row.id).slice(0, 6).toUpperCase() : "—");

        const tdTime = document.createElement("td");
        tdTime.className = "mono";
        tdTime.textContent = row.at ? vnShortTime.format(Date.parse(row.at)) : "—";

        const tdZone = document.createElement("td");
        tdZone.textContent = cities[row.zone]?.name || "Chưa có tọa độ";

        const tdStatus = document.createElement("td");
        const pill = document.createElement("span");
        pill.className = "cc-pill " + (row.sla_overdue ? "tone-red" : meta.tone);
        pill.textContent = row.sla_overdue && row.kind === "order" ? "Trễ hạn" : meta.label;
        tdStatus.append(pill);

        const tdDriver = document.createElement("td");
        tdDriver.className = "mono";
        tdDriver.textContent = row.driver_code || "—";

        tr.append(tdCode, tdTime, tdZone, tdStatus, tdDriver);
        return tr;
      }),
    );
  }

  function renderAlerts() {
    const raw = Array.isArray(snapshot?.alerts) ? snapshot.alerts : [];
    const items = raw
      .map(tagPoint)
      .filter((a) => (selectedZone < 0 || a.zone === selectedZone) && search.matchesRow(a));

    const list = $("alertsList");
    const empty = $("alertsEmpty");

    if (!items.length) {
      list.replaceChildren();
      list.hidden = true;
      empty.hidden = false;
      return;
    }

    list.hidden = false;
    empty.hidden = true;
    list.replaceChildren(
      ...items.map((a) => {
        const li = document.createElement("li");
        const style = ALERT_TAG[a.type] || { tag: "Cảnh báo", tone: "tone-amber" };
        const tone =
          a.severity === "critical"
            ? "tone-red"
            : a.severity === "high"
              ? "tone-red"
              : a.severity === "warning"
                ? "tone-amber"
                : style.tone;
        li.className = "cc-alert-item " + tone;
        li.onclick = () =>
          openDrawer({
            kind: a.type === "risk_high_critical"
              ? "risk"
              : a.type === "ticket_sla_overdue" || a.type === "auto_monitoring"
                ? "ticket"
                : "order",
            id: a.entity_id,
            order_id: a.order_id,
            code: a.code || "—",
            at: a.at,
            zone: a.zone,
            status: a.type,
            driver_code: a.driver_code,
            sla_overdue: a.severity === "critical" || a.severity === "high",
            title: a.message,
            is_auto: a.is_auto,
          });

        const tag = document.createElement("span");
        tag.className = "cc-alert-tag";
        tag.textContent = style.tag;

        const textWrap = document.createElement("div");
        textWrap.className = "cc-alert-text";
        const body = document.createElement("span");
        body.textContent = a.message || "—";
        const sub = document.createElement("small");
        sub.textContent = [
          a.code || null,
          a.driver_code || null,
          cities[a.zone]?.name || "Chưa có tọa độ",
          a.at ? vnShortTime.format(Date.parse(a.at)) : null,
        ]
          .filter(Boolean)
          .join(" · ");
        textWrap.append(body, sub);

        li.append(tag, textWrap);
        return li;
      }),
    );
  }

  function openClusterDrawer(layerKind, items) {
    if (!Array.isArray(items) || !items.length) return;
    if (items.length === 1) {
      openDrawer(mapRecordToDrawerItem(layerKind, items[0]));
      return;
    }

    const sorted = [...items].sort((a, b) => {
      const aAlert = Number(Boolean(a.late || a.overdue));
      const bAlert = Number(Boolean(b.late || b.overdue));
      if (aAlert !== bAlert) return bAlert - aAlert;
      const aTs = Date.parse(a.created_at || a.gps_at || 0) || 0;
      const bTs = Date.parse(b.created_at || b.gps_at || 0) || 0;
      return bTs - aTs;
    });

    activeCluster = { layerKind, items: sorted };
    activeDrawerItem = null;

    const sample = sorted[0];
    const zoneName = cities[sample.zone]?.name || "Chưa có tọa độ";
    const typeLabel =
      layerKind === "drivers"
        ? "tài xế"
        : layerKind === "tickets"
          ? "hồ sơ CSKH"
          : "đơn hàng";
    const alertCount = sorted.filter((it) => it.late || it.overdue).length;

    $("drawerCode").textContent =
      zoneName + " · Cụm " + fmt(sorted.length) + " " + typeLabel;
    $("drawerTitle").textContent = "Danh sách trong cụm bản đồ";

    const nodes = [];

    const summary = document.createElement("div");
    summary.className = "cc-cluster-summary";
    const summaryText = document.createElement("span");
    summaryText.textContent =
      fmt(sorted.length) +
      " " +
      typeLabel +
      (alertCount > 0 ? " · " + fmt(alertCount) + " trễ/quá hạn" : "") +
      " · Bấm dòng xem chi tiết";
    summary.append(summaryText);

    const pts = sorted.filter(hasPoint);
    if (pts.length > 1) {
      const lngs = pts.map((p) => p.lng);
      const lats = pts.map((p) => p.lat);
      const spread = Math.max(
        Math.max(...lngs) - Math.min(...lngs),
        Math.max(...lats) - Math.min(...lats),
      );
      if (spread > 0.0006) {
        const zoomBtn = document.createElement("button");
        zoomBtn.type = "button";
        zoomBtn.className = "cc-btn";
        zoomBtn.textContent = "Phóng to cụm";
        zoomBtn.onclick = () => map.zoomToPoints(pts);
        summary.append(zoomBtn);
      }
    }
    nodes.push(summary);

    const list = document.createElement("ul");
    list.className = "cc-cluster-list";
    for (const rawItem of sorted) {
      const mapped = mapRecordToDrawerItem(layerKind, rawItem);
      const meta = STATUS_META[mapped.status] || {
        label: mapped.status || "—",
        tone: "tone-cyan",
      };
      const li = document.createElement("li");
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cc-cluster-item";
      btn.onclick = () => openDrawer(mapped, { fromCluster: true });

      const top = document.createElement("div");
      top.className = "cc-cluster-item-top";
      const code = document.createElement("strong");
      code.className = "mono";
      code.textContent = mapped.code;
      const pill = document.createElement("span");
      pill.className = "cc-pill " + (mapped.sla_overdue ? "tone-red" : meta.tone);
      pill.textContent =
        mapped.sla_overdue && mapped.kind === "order" ? "Trễ hạn" : meta.label;
      top.append(code, pill);

      const sub = document.createElement("small");
      sub.textContent = [
        mapped.title || null,
        mapped.driver_code && mapped.kind !== "driver" ? mapped.driver_code : null,
        mapped.at ? vnShortTime.format(Date.parse(mapped.at)) : null,
      ]
        .filter(Boolean)
        .join(" · ");

      btn.append(top, sub);
      li.append(btn);
      list.append(li);
    }
    nodes.push(list);

    $("drawerBody").replaceChildren(...nodes);
    $("btnDrawerOpenCase").hidden = true;
    $("btnDrawerOpenJourney").hidden = true;
    $("drawerBackdrop").hidden = false;
    $("detailDrawer").hidden = false;
    renderFeed();
  }

  function openDrawer(item, options = {}) {
    if (!options.fromCluster) activeCluster = null;
    activeDrawerItem = item;
    $("drawerCode").textContent =
      (item.code || "Không có mã đơn") +
      (item.driver_code ? " · " + item.driver_code : "");
    $("drawerTitle").textContent = item.title || "Chi tiết bản ghi";

    const kvs = [
      ["Loại bản ghi", item.kind === "ticket" ? (item.is_auto ? "Nhật ký giám sát tự động" : "Hồ sơ CSKH") : item.kind === "risk" ? "Báo cáo rủi ro" : item.kind === "driver" ? "Tài xế (GPS ≤ 3 phút)" : "Đơn hàng"],
      ["Khu vực", cities[item.zone]?.name || "Chưa có tọa độ"],
      ["Trạng thái", STATUS_META[item.status]?.label || item.status || "—"],
      ["Thời điểm (GMT+7)", item.at ? vnShortTime.format(Date.parse(item.at)) : "—"],
      ["Tình trạng SLA / Hạn", item.sla_overdue ? "Quá hạn" : item.sla_due_at ? "Hạn: " + vnShortTime.format(Date.parse(item.sla_due_at)) : "Trong hạn / Không áp dụng"],
    ];
    if (!item.order_id) {
      kvs.push([
        "Bảo mật hiển thị",
        "Thông tin liên hệ (SĐT, địa chỉ chi tiết) được che trên tổng quan. Bấm 'Mở hồ sơ đầy đủ' để xử lý.",
      ]);
    }

    const bodyNodes = [];
    if (options.fromCluster && activeCluster) {
      const backBtn = document.createElement("button");
      backBtn.type = "button";
      backBtn.className = "cc-btn cc-cluster-back";
      backBtn.textContent =
        "← Quay lại danh sách cụm (" + fmt(activeCluster.items.length) + ")";
      backBtn.onclick = () =>
        openClusterDrawer(activeCluster.layerKind, activeCluster.items);
      bodyNodes.push(backBtn);
    }
    for (const [k, v] of kvs) {
      const box = document.createElement("div");
      box.className = "cc-kv";
      const sm = document.createElement("small");
      sm.textContent = k;
      const st = document.createElement("strong");
      st.textContent = v;
      box.append(sm, st);
      bodyNodes.push(box);
    }

    if (item.order_id) {
      const detailSlot = document.createElement("div");
      detailSlot.id = "drawerOrderDetailSlot";
      detailSlot.className = "cc-od-slot";
      if (orderDetailCache.has(item.order_id)) {
        detailSlot.append(
          orderDrawer.renderDetail(orderDetailCache.get(item.order_id)),
        );
      } else if (parent !== window) {
        detailSlot.append(orderDrawer.renderLoading());
        post("order_detail", { id: item.order_id });
      }
      bodyNodes.push(detailSlot);
    }

    $("drawerBody").replaceChildren(...bodyNodes);

    const openCaseBtn = $("btnDrawerOpenCase");
    openCaseBtn.hidden = item.kind !== "ticket" && item.kind !== "risk";
    const openJourneyBtn = $("btnDrawerOpenJourney");
    openJourneyBtn.hidden = !item.order_id;
    openJourneyBtn.classList.toggle("is-primary", openCaseBtn.hidden && !openJourneyBtn.hidden);

    $("drawerBackdrop").hidden = false;
    $("detailDrawer").hidden = false;
    renderFeed();
  }

  function closeDrawer() {
    activeDrawerItem = null;
    activeCluster = null;
    $("drawerBackdrop").hidden = true;
    $("detailDrawer").hidden = true;
    renderFeed();
  }

  function applyAnalyticsScope() {
    if (!snapshot) return;
    const isScoped = selectedZone >= 0 && selectedZone < outsideZone;
    if (isScoped) {
      const b = computeScopedBundle(selectedZone);
      const totalSnapOrders = Math.max(1, taggedOrders.length);
      const share = ((b.ordersCount * 100) / totalSnapOrders).toFixed(1).replace(".", ",");
      renderKpis(b.kpis, {
        scopeSub: b.zoneName + " · " + share + "% bản chụp",
        activeDrivers: b.driversCount,
        driversSub: fmt(b.readyDrivers) + " rảnh · " + fmt(b.busyDrivers) + " bận",
        onTimePct: b.onTimePct,
      });
      renderOverview(snapshot.overview, b);
      renderHexStatuses(b.statusCounts);
      charts.renderHourly(b.hourly);
      charts.renderComboPeak(b.hourly);
      charts.renderDonut(b.donuts, donutMode, { scoped: true });
      charts.renderTopCargo(b.topCargo);
      charts.renderRadarAndGauges({
        successPct: b.kpis.success_rate_pct,
        onTimePct: b.onTimePct,
        rating: snapshot.reviews_summary?.avg_rating ?? null,
        fleetPct: b.fleetPct,
        slaPct: b.slaPct,
        scopeLabel: b.zoneName,
      });
      renderTopRegions(b);
      return;
    }

    const kpis = snapshot.kpis || {};
    const ov = snapshot.overview || {};
    const totalOrd = kpis.total_orders ?? 0;
    const lateOrd = (kpis.delivered_late_count ?? 0) + (kpis.active_overdue_orders ?? 0);
    const onTimeNat = totalOrd > 0 ? (Math.max(0, totalOrd - lateOrd) * 100) / totalOrd : null;
    const appDrv = ov.approved_drivers ?? 0;
    const onlDrv = ov.online_drivers ?? taggedDrivers.length;
    const rdyDrv = ov.ready_drivers_3m ?? 0;
    const fleetNat = appDrv > 0 ? (onlDrv * 100) / appDrv : null;
    const openTkt = kpis.live_open_human_tickets ?? 0;
    const overTkt = kpis.live_overdue_human_tickets ?? 0;
    const slaNat = openTkt > 0 ? (Math.max(0, openTkt - overTkt) * 100) / openTkt : 100;

    renderKpis(kpis, {
      activeDrivers: taggedDrivers.length,
      driversSub: "Sẵn sàng ≤3p: " + fmt(rdyDrv),
      onTimePct: onTimeNat,
    });
    renderOverview(ov, null);
    renderHexStatuses(snapshot.status_counts);
    charts.renderHourly(snapshot.hourly);
    charts.renderComboPeak(snapshot.hourly);
    charts.renderDonut(snapshot.donuts, donutMode, { scoped: false });
    charts.renderTopCargo(snapshot.top_cargo);
    charts.renderRadarAndGauges({
      successPct: kpis.success_rate_pct ?? null,
      onTimePct: onTimeNat,
      rating: snapshot.reviews_summary?.avg_rating ?? null,
      fleetPct: fleetNat,
      slaPct: slaNat,
      scopeLabel: "Toàn quốc",
    });
    renderTopRegions(null);
  }

  function renderRegionalViews() {
    const select = $("provinceSelect");
    if (select) {
      select.value = String(selectedZone);
      select.classList.toggle("is-active", selectedZone >= 0);
    }
    $("ccApp")?.classList.toggle(
      "is-province-focused",
      selectedZone >= 0 && selectedZone < outsideZone,
    );
    renderMapSelectionBadge();
    applyAnalyticsScope();
    renderFeed();
    renderAlerts();
  }

  function renderAll() {
    if (!snapshot) return;
    setLoading(false);
    const meta = snapshot.meta || {};
    currentRange = meta.range || currentRange;
    const synced = meta.generated_at ? vnTime.format(Date.parse(meta.generated_at)) : "--:--:--";
    $("rangeLabel").textContent =
      "Kỳ đang xem: " + (RANGE_LABELS[currentRange] || currentRange) +
      " · Đồng bộ " + synced + " GMT+7";

    taggedOrders = (snapshot.map_data?.orders || []).map(tagPoint);
    taggedDrivers = (snapshot.map_data?.drivers || []).map(tagPoint);
    taggedTickets = (snapshot.map_data?.tickets || []).map(tagPoint);

    renderReviews(snapshot.reviews_summary);
    map.setData({
      orders: taggedOrders,
      drivers: taggedDrivers,
      tickets: taggedTickets,
    });
    renderProvinceSelect();
    renderRegionalViews();
  }

  // UI Event Bindings
  $("btnFullscreen").onclick = () => {
    if (!document.fullscreenElement) document.documentElement.requestFullscreen?.();
    else document.exitFullscreen?.();
  };
  $("btnRefresh").onclick = () => {
    setLoading(true);
    post("refresh");
  };
  $("btnReconnect").onclick = () => {
    setLoading(true);
    post("reconnect");
  };
  $("btnArchives").onclick = () => post("archives");
  $("btnClearRegion").onclick = () => selectZone(-1);
  $("btnClearMapSelection").onclick = () => selectZone(-1);
  $("provinceSelect").addEventListener("change", (e) => {
    const parsed = Number.parseInt(e.target.value, 10);
    selectZone(Number.isNaN(parsed) ? -1 : parsed);
  });

  $("rangeFilter").addEventListener("click", (e) => {
    const btn = e.target.closest("[data-range]");
    if (!btn) return;
    const next = btn.dataset.range;
    if (next === currentRange) return;
    currentRange = next;
    $("rangeFilter").querySelectorAll("[data-range]").forEach((b) => {
      const active = b.dataset.range === next;
      b.classList.toggle("is-active", active);
      b.setAttribute("aria-pressed", String(active));
    });
    setLoading(true);
    post("range", { range: next });
  });

  $("macroRegionFilter").addEventListener("click", (e) => {
    const btn = e.target.closest("[data-macro]");
    if (!btn) return;
    const next = btn.dataset.macro;
    syncMacroButtons(next);
    selectedZone = -1;
    map.setMacro(next);
    renderRegionalViews();
  });

  $("mapLayerToggle").addEventListener("click", (e) => {
    const btn = e.target.closest("[data-layer]");
    if (!btn) return;
    const next = btn.dataset.layer;
    $("mapLayerToggle").querySelectorAll("[data-layer]").forEach((b) => {
      const active = b.dataset.layer === next;
      b.classList.toggle("is-active", active);
      b.setAttribute("aria-pressed", String(active));
    });
    map.setLayer(next);
  });

  let streetBasemap = false;
  $("btnMapBasemap").onclick = () => {
    streetBasemap = !streetBasemap;
    $("btnMapBasemap").setAttribute("aria-pressed", String(streetBasemap));
    $("btnMapBasemap").textContent = streetBasemap ? "Chỉ địa giới" : "Đường phố 3D";
    map.setStreetBasemap(streetBasemap);
  };
  $("btnZoomDataRegion").onclick = () => map.zoomToDataRegion();
  $("btnZoomIn").onclick = () => map.zoomBy(1.3);
  $("btnZoomOut").onclick = () => map.zoomBy(1 / 1.3);
  $("btnZoomReset").onclick = () => map.resetView();

  $("hexStatusGrid").addEventListener("click", (e) => {
    const btn = e.target.closest("[data-status]");
    if (!btn) return;
    const key = btn.dataset.status;
    selectedHexStatus = selectedHexStatus === key ? null : key;
    $("hexStatusGrid").querySelectorAll("[data-status]").forEach((b) => {
      b.setAttribute("aria-pressed", String(b.dataset.status === selectedHexStatus));
    });
    renderFeed();
  });

  $("donutModeSwitch").addEventListener("click", (e) => {
    const btn = e.target.closest("[data-donut]");
    if (!btn) return;
    donutMode = btn.dataset.donut;
    $("donutModeSwitch").querySelectorAll("[data-donut]").forEach((b) => {
      const active = b.dataset.donut === donutMode;
      b.classList.toggle("is-active", active);
      b.setAttribute("aria-pressed", String(active));
    });
    if (snapshot) {
      applyAnalyticsScope();
    }
  });

  window.addEventListener("keydown", (e) => {
    if (e.key === "Escape") {
      if (!$("detailDrawer").hidden) {
        closeDrawer();
      } else if (selectedZone >= 0) {
        selectZone(-1);
      }
    }
  });

  $("btnDrawerClose").onclick = closeDrawer;
  $("drawerBackdrop").onclick = closeDrawer;
  $("btnDrawerOpenCase").onclick = () => {
    if (!activeDrawerItem) return;
    if (activeDrawerItem.kind === "risk") post("risk", { id: activeDrawerItem.id });
    else if (activeDrawerItem.kind === "ticket") post("case", { id: activeDrawerItem.id });
  };
  $("btnDrawerOpenJourney").onclick = () => {
    if (activeDrawerItem?.order_id) post("journey", { id: activeDrawerItem.order_id });
  };

  window.addEventListener("resize", () => {
    if (snapshot) applyAnalyticsScope();
  });

  // Receive live data from Flutter TwinFrame
  window.addEventListener("message", (event) => {
    if (
      event.origin !== location.origin ||
      event.source !== parent ||
      typeof event.data !== "string"
    ) {
      return;
    }
    let msg;
    try {
      msg = JSON.parse(event.data);
    } catch {
      return;
    }
    if (msg?.channel !== "gh-twin") return;

    if (msg.type === "realtime") {
      setRealtimeState(msg.status);
      return;
    }
    if (msg.type === "denied") {
      setLoading(false);
      setRealtimeState(
        "error",
        "Tài khoản hiện tại không có quyền xem Trung tâm điều hành CSKH (yêu cầu role CSKH đang hoạt động).",
      );
      return;
    }
    if (msg.type === "error") {
      setLoading(false);
      setRealtimeState(
        "error",
        "Không đồng bộ được dữ liệu từ Supabase. Đang giữ bản chụp gần nhất và tự thử lại sau 30 giây.",
      );
      return;
    }
    if (msg.type === "order_detail" && msg.id) {
      if (!msg.error && msg.data) {
        orderDetailCache.set(msg.id, msg.data);
      }
      if (activeDrawerItem?.order_id === msg.id) {
        const slot = $("drawerOrderDetailSlot");
        if (slot) {
          slot.replaceChildren(
            msg.error
              ? orderDrawer.renderError(() => {
                  slot.replaceChildren(orderDrawer.renderLoading());
                  post("order_detail", { id: msg.id });
                })
              : orderDrawer.renderDetail(msg.data),
          );
        }
      }
      return;
    }
    if (msg.type === "search_orders") {
      const tagged = Array.isArray(msg.items) ? msg.items.map(tagPoint) : [];
      search.receiveRemoteOrders(msg.query || "", tagged);
      return;
    }
    if (msg.type === "snapshot" && msg.data) {
      snapshot = msg.data;
      orderDetailCache.clear();
      renderAll();
      search.refresh();
    }
  });

  renderProvinceSelect();

  if (parent === window) {
    setRealtimeState(
      "disconnected",
      "Mở tab Giám sát trong Operations Web (role CSKH) để kết nối dữ liệu thời gian thực từ Supabase.",
    );
  } else {
    setLoading(true);
    post("ready");
  }
})();
