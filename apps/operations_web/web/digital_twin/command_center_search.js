"use strict";

// Tìm kiếm nhanh trên Trung tâm điều hành CSKH:
// - Lọc tức thì trên snapshot (mã đơn, mã TX, hồ sơ CSKH, 34 tỉnh/thành — không phân biệt dấu)
// - Gọi tra cứu bổ sung trên Supabase theo mã vận đơn nếu kỳ đang xem chưa có đơn đó (chỉ đọc, che PII)
function createCommandCenterSearch({
  fmt,
  vnShortTime,
  statusMeta,
  getState,
  onQueryChange,
  onRequestRemote,
  onSelectProvince,
  onSelectRecord,
}) {
  const wrap = document.getElementById("ccSearchWrap");
  const input = document.getElementById("ccSearchInput");
  const clearBtn = document.getElementById("btnClearSearch");
  const panel = document.getElementById("ccSearchResults");

  let query = "";
  let normalized = "";
  let remoteQuery = "";
  let remoteOrders = [];
  let remoteLoading = false;
  let remoteTimer = null;
  let flatActions = [];

  function normalizeText(value) {
    return String(value || "")
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .replace(/đ/g, "d")
      .replace(/Đ/g, "D")
      .toLowerCase()
      .trim();
  }

  function matchesRow(row) {
    if (!normalized) return true;
    const zoneName = cities[row.zone]?.name || "";
    const haystack = normalizeText(
      [
        row.code,
        row.driver_code,
        row.title,
        row.message,
        row.subject,
        zoneName,
        statusMeta[row.status]?.label || row.status,
      ].join(" "),
    );
    return haystack.includes(normalized);
  }

  function formatTime(iso) {
    if (!iso) return "";
    const ts = Date.parse(iso);
    return Number.isNaN(ts) ? "" : vnShortTime.format(ts);
  }

  function buildResults() {
    if (!normalized) {
      flatActions = [];
      panel.hidden = true;
      return;
    }

    const { orders, tickets, drivers } = getState();
    const orderCounts = new Map();
    for (const o of orders) {
      orderCounts.set(o.zone, (orderCounts.get(o.zone) || 0) + 1);
    }

    const matchedProvinces = [];
    for (let i = 0; i < provinces.length; i++) {
      const name = cities[i]?.name || provinces[i].name;
      if (normalizeText(name).includes(normalized)) {
        matchedProvinces.push({ zone: i, name, count: orderCounts.get(i) || 0 });
      }
    }
    matchedProvinces.sort(
      (a, b) => b.count - a.count || a.name.localeCompare(b.name, "vi"),
    );

    const seenOrderIds = new Set();
    const matchedOrders = [];
    for (const o of orders) {
      const hay = normalizeText(
        [o.code, o.driver_code, cities[o.zone]?.name, o.item_category].join(" "),
      );
      if (hay.includes(normalized)) {
        seenOrderIds.add(o.id);
        matchedOrders.push(o);
      }
    }
    if (remoteQuery === normalized) {
      for (const r of remoteOrders) {
        if (!seenOrderIds.has(r.id)) {
          seenOrderIds.add(r.id);
          matchedOrders.push({ ...r, remote: true });
        }
      }
    }

    const matchedTickets = tickets.filter((t) =>
      normalizeText(
        [t.code, t.subject, t.driver_code, cities[t.zone]?.name].join(" "),
      ).includes(normalized),
    );

    const matchedDrivers = drivers.filter((d) =>
      normalizeText(
        [d.code, d.vehicle_type, cities[d.zone]?.name].join(" "),
      ).includes(normalized),
    );

    flatActions = [];
    const frag = document.createDocumentFragment();

    function addGroup(title, items, renderItem) {
      if (!items.length) return;
      const head = document.createElement("div");
      head.className = "cc-search-group";
      head.textContent = title + " (" + fmt(items.length) + ")";
      frag.append(head);
      for (const item of items.slice(0, 6)) {
        frag.append(renderItem(item));
      }
    }

    addGroup("Đơn hàng", matchedOrders, (o) => {
      const meta = statusMeta[o.status] || { label: o.status || "—", tone: "tone-cyan" };
      const action = () => {
        closePanel();
        onSelectRecord("orders", o);
      };
      flatActions.push(action);

      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cc-search-item";
      btn.onclick = action;

      const top = document.createElement("div");
      top.className = "cc-search-item-top";
      const code = document.createElement("strong");
      code.className = "mono";
      code.textContent = o.code || "—";
      const pill = document.createElement("span");
      pill.className = "cc-pill " + (o.late ? "tone-red" : meta.tone);
      pill.textContent = o.late ? "Trễ hạn" : meta.label;
      top.append(code, pill);

      const sub = document.createElement("small");
      sub.textContent = [
        cities[o.zone]?.name || "Chưa có tọa độ",
        o.driver_code || null,
        formatTime(o.created_at),
        o.remote ? "Ngoài kỳ đang xem" : null,
      ]
        .filter(Boolean)
        .join(" · ");

      btn.append(top, sub);
      return btn;
    });

    addGroup("Hồ sơ CSKH", matchedTickets, (t) => {
      const meta = statusMeta[t.status] || { label: t.status || "—", tone: "tone-amber" };
      const action = () => {
        closePanel();
        onSelectRecord("tickets", t);
      };
      flatActions.push(action);

      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cc-search-item";
      btn.onclick = action;

      const top = document.createElement("div");
      top.className = "cc-search-item-top";
      const code = document.createElement("strong");
      code.className = "mono";
      code.textContent =
        t.code || "HS-" + String(t.id || "").slice(0, 6).toUpperCase();
      const pill = document.createElement("span");
      pill.className = "cc-pill " + (t.overdue ? "tone-red" : meta.tone);
      pill.textContent = t.overdue ? "Quá hạn SLA" : meta.label;
      top.append(code, pill);

      const sub = document.createElement("small");
      sub.textContent = [
        t.subject || "Hồ sơ CSKH",
        cities[t.zone]?.name || "Chưa có tọa độ",
      ]
        .filter(Boolean)
        .join(" · ");

      btn.append(top, sub);
      return btn;
    });

    addGroup("Tỉnh / Thành phố", matchedProvinces, (p) => {
      const action = () => {
        closePanel();
        onSelectProvince(p.zone);
      };
      flatActions.push(action);

      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cc-search-item";
      btn.onclick = action;

      const top = document.createElement("div");
      top.className = "cc-search-item-top";
      const name = document.createElement("strong");
      name.textContent = p.name;
      const count = document.createElement("span");
      count.className = "mono cc-search-count";
      count.textContent = fmt(p.count) + " đơn";
      top.append(name, count);

      btn.append(top);
      return btn;
    });

    addGroup("Tài xế (GPS ≤ 3p)", matchedDrivers, (d) => {
      const action = () => {
        closePanel();
        onSelectRecord("drivers", d);
      };
      flatActions.push(action);

      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "cc-search-item";
      btn.onclick = action;

      const top = document.createElement("div");
      top.className = "cc-search-item-top";
      const code = document.createElement("strong");
      code.className = "mono";
      code.textContent = d.code || "TX";
      const pill = document.createElement("span");
      pill.className = "cc-pill tone-emerald";
      pill.textContent = d.busy ? "Đang giao" : d.ready ? "Sẵn sàng" : "Online";
      top.append(code, pill);

      const sub = document.createElement("small");
      sub.textContent = [
        d.vehicle_type || "Xe máy",
        cities[d.zone]?.name || "Chưa có tọa độ",
      ].join(" · ");

      btn.append(top, sub);
      return btn;
    });

    if (!flatActions.length) {
      const empty = document.createElement("div");
      empty.className = "cc-search-empty";
      empty.textContent = remoteLoading
        ? "Đang tìm mã vận đơn trên toàn hệ thống..."
        : 'Không tìm thấy kết quả phù hợp cho "' + query + '".';
      frag.append(empty);
    } else if (remoteLoading) {
      const note = document.createElement("div");
      note.className = "cc-search-note";
      note.textContent = "Đang kiểm tra thêm đơn ngoài kỳ hiện tại...";
      frag.append(note);
    }

    panel.replaceChildren(frag);
    panel.hidden = false;
  }

  function closePanel() {
    panel.hidden = true;
  }

  function clear() {
    query = "";
    normalized = "";
    remoteQuery = "";
    remoteOrders = [];
    remoteLoading = false;
    clearTimeout(remoteTimer);
    input.value = "";
    clearBtn.hidden = true;
    closePanel();
    onQueryChange("");
  }

  function scheduleRemoteLookup() {
    clearTimeout(remoteTimer);
    if (normalized.length < 3) {
      remoteLoading = false;
      return;
    }
    remoteLoading = true;
    const requested = query.trim();
    const requestedNorm = normalized;
    remoteTimer = setTimeout(() => {
      if (normalized !== requestedNorm) return;
      onRequestRemote(requested);
    }, 260);
  }

  input.addEventListener("input", () => {
    query = input.value;
    normalized = normalizeText(query);
    clearBtn.hidden = !query.length;
    if (!normalized) {
      remoteQuery = "";
      remoteOrders = [];
      remoteLoading = false;
      clearTimeout(remoteTimer);
      closePanel();
    } else {
      scheduleRemoteLookup();
      buildResults();
    }
    onQueryChange(normalized);
  });

  input.addEventListener("focus", () => {
    if (normalized) buildResults();
  });

  input.addEventListener("keydown", (e) => {
    if (e.key === "Escape") {
      if (query) clear();
      else closePanel();
      input.blur();
    } else if (e.key === "Enter" && flatActions.length) {
      e.preventDefault();
      flatActions[0]();
    }
  });

  clearBtn.onclick = () => {
    clear();
    input.focus();
  };

  document.addEventListener("click", (e) => {
    if (!wrap.contains(e.target)) closePanel();
  });

  document.addEventListener("keydown", (e) => {
    if (
      e.key === "/" &&
      !e.ctrlKey &&
      !e.metaKey &&
      !e.altKey &&
      document.activeElement?.tagName !== "INPUT" &&
      document.activeElement?.tagName !== "TEXTAREA" &&
      document.activeElement?.tagName !== "SELECT"
    ) {
      e.preventDefault();
      input.focus();
      input.select();
    }
  });

  return {
    matchesRow,
    refresh: () => {
      if (!panel.hidden && normalized) buildResults();
    },
    receiveRemoteOrders: (rawQ, items) => {
      const qNorm = normalizeText(rawQ);
      if (qNorm !== normalized) return;
      remoteLoading = false;
      remoteQuery = qNorm;
      remoteOrders = Array.isArray(items) ? items : [];
      buildResults();
    },
    getQuery: () => normalized,
  };
}
