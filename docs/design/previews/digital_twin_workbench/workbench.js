"use strict";

(() => {
  const byId = (id) => document.getElementById(id);
  const view = byId("workbench");
  const search = byId("queue-search");
  const queue = byId("queue-list");
  const eventList = byId("events");
  const note = byId("note-text");
  const compact = matchMedia("(max-width: 1119px)");
  const make = (tag, value, className) => {
    const element = document.createElement(tag);
    if (value) element.textContent = value;
    if (className) element.className = className;
    return element;
  };

  function newWorkspace(selected) {
    return {
      selected, filter: "all", search: "", eventScope: "case", view: "queue",
      owned: new Set(), pinned: new Set(), drafts: new Map(), notes: new Map(),
      panes: new Map(), activity: [],
    };
  }

  const workspaces = {
    support: newWorkspace("GH-24018"),
    admin: newWorkspace("GH-24031"),
  };
  workspaces.support.owned.add("GH-24031");
  let role = "support";

  const workspace = () => workspaces[role];
  const visibleCases = () => role === "support" ? demoCases : demoCases.filter((record) => record.adminDue !== undefined);
  const activeCase = () => visibleCases().find(({ id }) => id === workspace().selected);
  const due = (record) => role === "support" ? record.due : record.adminDue;
  const tone = (record) => due(record) < 0 ? "critical" : due(record) <= 5 ? "warning" : "normal";
  const sla = (record) => {
    const minutes = due(record);
    return minutes < 0 ? "Quá " + Math.abs(minutes) + " phút" : "Còn " + minutes + " phút";
  };
  const announce = (text) => { byId("announcement").textContent = text; };

  function normalize(value) {
    return value.toLowerCase().normalize("NFD").replace(/\p{M}/gu, "").replaceAll("đ", "d").replace(/[^a-z0-9]/g, "");
  }

  function pressGroup(id, key, value) {
    for (const button of byId(id).querySelectorAll("button")) {
      button.setAttribute("aria-pressed", String(button.dataset[key] === value));
    }
  }

  function showView(name) {
    workspace().view = name;
    view.dataset.view = name;
    pressGroup("compact-nav", "view", name);
  }

  function selectCase(id) {
    workspace().selected = id;
    if (compact.matches) showView("case");
    render();
    if (compact.matches) byId("case-title").focus();
    announce("Đã mở hồ sơ " + id);
  }

  const updateMap = setupCityMap({
    scene: byId("scene"), canvas: byId("map"), pins: byId("map-pins"),
    zoomIn: byId("zoom-in"), zoomOut: byId("zoom-out"), reset: byId("map-reset"),
    selectCase,
  });

  function replaceList(list, entries) {
    const focused = list.contains(document.activeElement) && document.activeElement.dataset.key;
    list.replaceChildren(...entries);
    if (focused) {
      [...list.querySelectorAll("button")].find((button) => button.dataset.key === focused)?.focus({ preventScroll: true });
    }
  }

  function renderQueue() {
    const current = workspace();
    const query = normalize(current.search);
    const records = [...visibleCases()].sort((first, second) => due(first) - due(second));
    const filtered = records.filter((record) => {
      const matchesQuery = normalize([record.id, record.title, record.area, record.kind].join(" ")).includes(query);
      if (current.filter === "mine") return matchesQuery && current.owned.has(record.id);
      if (current.filter === "saved") return matchesQuery && current.pinned.has(record.id);
      return matchesQuery;
    });

    byId("metric-total").textContent = records.length;
    byId("metric-late").textContent = records.filter((record) => due(record) < 0).length;
    byId("queue-count").textContent = filtered.length;
    byId("queue-empty").hidden = filtered.length > 0;
    pressGroup("queue-filters", "filter", current.filter);
    replaceList(queue, filtered.map((record) => {
      const item = make("li");
      const button = make("button", "", "queue-row");
      button.type = "button";
      button.dataset.key = record.id;
      button.setAttribute("aria-pressed", String(record.id === current.selected));
      const heading = make("span", "", "row-top");
      const pinned = current.pinned.has(record.id) ? " · Đã ghim" : "";
      heading.append(make("span", record.id + pinned, "case-code"), make("span", sla(record), "sla " + tone(record)));
      const owner = current.owned.has(record.id) ? " · Của tôi" : "";
      button.append(heading, make("strong", record.title), make("span", record.kind + owner, "row-meta"));
      button.addEventListener("click", () => selectCase(record.id));
      item.append(button);
      return item;
    }));
  }

  function renderEvents() {
    const current = workspace();
    const records = current.eventScope === "case" ? [activeCase()] : visibleCases();
    const events = records.flatMap(({ id, events }) =>
      events.map(([time, title]) => ({ id, time, title }))
    );
    const activity = current.activity.filter(({ id }) => records.some((record) => record.id === id));
    const entries = [...activity, ...events].sort((first, second) => second.time.localeCompare(first.time));
    replaceList(eventList, entries.map(({ id, time, title }, index) => {
      const item = make("li");
      const button = make("button", "", "event-row");
      button.type = "button";
      button.dataset.key = id + index;
      const timeLabel = make("time", time);
      timeLabel.dateTime = time;
      button.append(timeLabel, make("strong", title), make("small", id));
      button.addEventListener("click", () => selectCase(id));
      item.append(button);
      return item;
    }));
  }

  function renderCase() {
    const record = activeCase();
    const current = workspace();
    const pane = current.panes.get(record.id) ?? "overview";
    const owned = current.owned.has(record.id);
    const pinned = current.pinned.has(record.id);
    byId("case-code").textContent = record.id + " · " + record.kind;
    byId("case-title").textContent = record.title;
    byId("case-sla").textContent = sla(record);
    byId("case-sla").className = "sla " + tone(record);
    byId("case-owner").textContent = role === "admin" ? "Chờ rà soát" : owned ? "Tôi phụ trách" : "Chưa tiếp nhận";
    byId("pin-case").textContent = pinned ? "Bỏ ghim" : "Ghim";
    byId("pin-case").setAttribute("aria-pressed", String(pinned));
    byId("case-next").textContent = role === "admin" ? record.adminNext : record.next;
    byId("case-summary").textContent = record.summary;
    const facts = [
      ["Trạng thái đơn", record.orderStatus], ["Khu vực", record.area],
      ["Tài xế", record.driver], ["GPS cuối", record.lastGps],
    ];
    byId("case-facts").replaceChildren(...facts.map(([key, value]) => {
      const fact = make("div");
      fact.append(make("dt", key), make("dd", value));
      return fact;
    }));
    pressGroup("case-tabs", "pane", pane);
    byId("overview").hidden = pane !== "overview";
    byId("notes").hidden = pane !== "notes";
    byId("case-action").parentElement.hidden = pane === "notes";
    byId("case-action").textContent = role === "admin" ? "Ghi chú rà soát" : owned ? "Mở ghi chú" : "Nhận xử lý";
    note.value = current.drafts.get(record.id) ?? "";
    byId("draft-status").textContent = note.value ? "Bản nháp giữ trong phiên này" : "";
    const notes = current.notes.get(record.id) ?? [];
    byId("notes-list").replaceChildren(...notes.map((value) => {
      const item = make("li");
      item.append(make("time", "14:30 · Tôi"), make("p", value));
      return item;
    }));
  }

  function render() {
    const current = workspace();
    const record = activeCase();
    renderQueue();
    renderCase();
    renderEvents();
    byId("map-context").textContent = record.point
      ? record.id + " · " + record.area
      : record.id + " · Hồ sơ chưa có vị trí";
    updateMap(visibleCases(), current.selected, tone, sla);
  }

  function onButton(group, key, handler) {
    byId(group).addEventListener("click", (event) => {
      const button = event.target.closest("button[data-" + key + "]");
      if (button) handler(button.dataset[key]);
    });
  }

  onButton("roles", "role", (nextRole) => {
    role = nextRole;
    const current = workspace();
    pressGroup("roles", "role", role);
    search.value = current.search;
    byId("event-scope").value = current.eventScope;
    showView(current.view);
    render();
  });

  onButton("compact-nav", "view", showView);
  onButton("queue-filters", "filter", (filter) => {
    workspace().filter = filter;
    renderQueue();
  });
  onButton("case-tabs", "pane", (pane) => {
    workspace().panes.set(activeCase().id, pane);
    renderCase();
  });
  search.addEventListener("input", () => {
    workspace().search = search.value;
    renderQueue();
  });
  byId("event-scope").addEventListener("change", (event) => {
    workspace().eventScope = event.target.value;
    renderEvents();
  });
  byId("pin-case").addEventListener("click", () => {
    const { id } = activeCase();
    const pinned = workspace().pinned;
    if (pinned.has(id)) {
      pinned.delete(id);
      announce("Đã bỏ ghim " + id);
    } else {
      pinned.add(id);
      announce("Đã ghim " + id);
    }
    renderCase();
    renderQueue();
  });

  byId("case-action").addEventListener("click", () => {
    const { id } = activeCase();
    const current = workspace();
    if (role === "support" && !current.owned.has(id)) {
      current.owned.add(id);
      current.activity.unshift({ id, time: "14:30", title: "Bạn tiếp nhận hồ sơ" });
      render();
      announce("Đã tiếp nhận " + id);
      return;
    }
    current.panes.set(id, "notes");
    renderCase();
    note.focus();
  });

  note.addEventListener("input", () => {
    workspace().drafts.set(activeCase().id, note.value);
    byId("draft-status").textContent = note.value ? "Bản nháp giữ trong phiên này" : "";
  });
  byId("note-form").addEventListener("submit", (event) => {
    event.preventDefault();
    const value = note.value.trim();
    if (!value) {
      byId("draft-status").textContent = "Nhập nội dung trước khi lưu.";
      note.focus();
      return;
    }
    const { id } = activeCase();
    const current = workspace();
    current.notes.set(id, [value, ...(current.notes.get(id) ?? [])]);
    current.drafts.delete(id);
    current.activity.unshift({ id, time: "14:30", title: "Bạn lưu ghi chú nội bộ" });
    renderCase();
    renderEvents();
    byId("draft-status").textContent = "Đã lưu ghi chú trong phiên mô phỏng.";
  });

  render();
})();
