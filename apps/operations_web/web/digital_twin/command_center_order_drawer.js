"use strict";

// Render phần chi tiết đơn hàng thực tế nạp theo yêu cầu từ Supabase vào #drawerBody.
function createCommandCenterOrderDrawer({
  fmt,
  vnShortTime,
  statusMeta,
  cargoLabel,
}) {
  const money = (v) =>
    v == null ? "—" : Number(v).toLocaleString("vi-VN") + " ₫";

  const PAYMENT_LABELS = {
    cash: "Tiền mặt",
    wallet: "Ví điện tử",
    business_wallet: "Ví doanh nghiệp",
    bank_transfer: "Chuyển khoản",
    cod: "Thu hộ COD",
    paid: "Đã thanh toán",
    pending: "Chờ thanh toán",
    unpaid: "Chưa thanh toán",
    refunded: "Đã hoàn tiền",
    sender: "Người gửi trả",
    recipient: "Người nhận trả",
    receiver: "Người nhận trả",
  };

  const STAGE_LABELS = {
    pickup: "Ảnh lấy hàng",
    delivery: "Ảnh giao hàng",
    return: "Ảnh trả hàng",
  };

  function section(title) {
    const wrap = document.createElement("section");
    wrap.className = "cc-od-section";
    const h = document.createElement("h3");
    h.className = "cc-od-title";
    h.textContent = title;
    wrap.append(h);
    return wrap;
  }

  function kvRow(label, value, { mono = false, tone = "" } = {}) {
    const row = document.createElement("div");
    row.className = "cc-od-row";
    const k = document.createElement("span");
    k.textContent = label;
    const v = document.createElement("strong");
    if (mono) v.className = "mono";
    if (tone) v.classList.add(tone);
    v.textContent = value || "—";
    row.append(k, v);
    return row;
  }

  function formatTime(iso) {
    if (!iso) return "—";
    const ts = Date.parse(iso);
    return Number.isNaN(ts) ? "—" : vnShortTime.format(ts);
  }

  function renderLoading() {
    const box = document.createElement("div");
    box.className = "cc-od-state";
    box.textContent = "Đang tải chi tiết đơn hàng từ Supabase...";
    return box;
  }

  function renderError(onRetry) {
    const box = document.createElement("div");
    box.className = "cc-od-state is-error";
    const span = document.createElement("span");
    span.textContent = "Không tải được chi tiết đơn hàng.";
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "cc-btn";
    btn.textContent = "Thử lại";
    btn.onclick = onRetry;
    box.append(span, btn);
    return box;
  }

  function renderDetail(detail) {
    if (!detail) {
      const box = document.createElement("div");
      box.className = "cc-od-state";
      box.textContent = "Không tìm thấy thông tin chi tiết của đơn hàng này.";
      return box;
    }

    const frag = document.createDocumentFragment();

    // 1. Lộ trình & mốc thời gian
    const routeSec = section("Lộ trình & Thời gian (GMT+7)");
    const routeBox = document.createElement("div");
    routeBox.className = "cc-od-route";
    const pickup = document.createElement("div");
    pickup.className = "cc-od-point is-pickup";
    pickup.innerHTML = "<small>Điểm lấy hàng</small>";
    const pickupVal = document.createElement("strong");
    pickupVal.textContent = detail.pickup_address || "Chưa có địa chỉ lấy";
    pickup.append(pickupVal);

    const drop = document.createElement("div");
    drop.className = "cc-od-point is-drop";
    drop.innerHTML = "<small>Điểm giao hàng</small>";
    const dropVal = document.createElement("strong");
    dropVal.textContent = detail.delivery_address || "Chưa có địa chỉ giao";
    drop.append(dropVal);
    routeBox.append(pickup, drop);
    routeSec.append(routeBox);

    routeSec.append(
      kvRow("Tạo đơn", formatTime(detail.created_at), { mono: true }),
      kvRow("Lấy hàng thực tế", formatTime(detail.actual_picked_up_at), { mono: true }),
      kvRow("Hạn giao dự kiến", formatTime(detail.estimated_delivery_at), { mono: true }),
      kvRow("Giao hàng thực tế", formatTime(detail.actual_delivered_at), { mono: true }),
    );
    if (detail.cancelled_at) {
      routeSec.append(
        kvRow("Thời điểm huỷ", formatTime(detail.cancelled_at), {
          mono: true,
          tone: "tone-red",
        }),
      );
    }
    frag.append(routeSec);

    // 2. Liên hệ các bên
    const contactSec = section("Liên hệ đơn hàng");
    contactSec.append(
      kvRow(
        "Người gửi",
        [detail.customer_name, detail.customer_phone].filter(Boolean).join(" · ") || "—",
      ),
      kvRow(
        "Người nhận",
        [detail.recipient_name, detail.recipient_phone].filter(Boolean).join(" · ") || "—",
      ),
      kvRow(
        "Tài xế phụ trách",
        [detail.driver_name, detail.driver_phone].filter(Boolean).join(" · ") ||
          "Chưa phân công",
      ),
    );
    frag.append(contactSec);

    // 3. Hàng hóa & Thanh toán
    const financeSec = section("Hàng hóa & Thanh toán");
    financeSec.append(
      kvRow(
        "Loại / Tên hàng",
        [cargoLabel(detail.item_category), detail.item_name]
          .filter(Boolean)
          .join(" · "),
      ),
    );
    if (detail.item_weight_kg != null) {
      financeSec.append(
        kvRow("Khối lượng", Number(detail.item_weight_kg).toLocaleString("vi-VN") + " kg", {
          mono: true,
        }),
      );
    }
    if (Array.isArray(detail.items) && detail.items.length) {
      const itemsList = document.createElement("ul");
      itemsList.className = "cc-od-items";
      for (const it of detail.items) {
        const li = document.createElement("li");
        const name = document.createElement("span");
        name.textContent = it.name + " × " + fmt(it.quantity);
        const price = document.createElement("strong");
        price.className = "mono";
        price.textContent = money(it.price);
        li.append(name, price);
        itemsList.append(li);
      }
      financeSec.append(itemsList);
    }
    financeSec.append(
      kvRow("Tổng tiền", money(detail.total_price), { mono: true }),
      kvRow("Phí giao hàng", money(detail.delivery_fee), { mono: true }),
    );
    if (Number(detail.goods_value) > 0) {
      financeSec.append(kvRow("Giá trị hàng", money(detail.goods_value), { mono: true }));
    }
    if (Number(detail.cod_collection_amount) > 0) {
      financeSec.append(
        kvRow("Thu hộ COD", money(detail.cod_collection_amount), { mono: true }),
      );
    }
    financeSec.append(
      kvRow(
        "Thanh toán",
        [
          PAYMENT_LABELS[detail.payment_method] || detail.payment_method,
          PAYMENT_LABELS[detail.payment_status] || detail.payment_status,
          PAYMENT_LABELS[detail.delivery_fee_payer] || detail.delivery_fee_payer,
        ]
          .filter(Boolean)
          .join(" · "),
      ),
    );
    if (detail.note) financeSec.append(kvRow("Ghi chú đơn", detail.note));
    if (detail.status_note) {
      financeSec.append(kvRow("Ghi chú trạng thái", detail.status_note));
    }
    frag.append(financeSec);

    // 4. Ảnh bằng chứng & hàng hóa
    const photos = [];
    if (detail.item_image_url) {
      photos.push({ label: "Ảnh hàng hóa", url: detail.item_image_url });
    }
    if (Array.isArray(detail.proofs)) {
      for (const p of detail.proofs) {
        if (!p.url) continue;
        const stageText =
          STAGE_LABELS[p.stage] ||
          (String(p.stage || "").startsWith("pickup")
            ? "Ảnh lấy hàng"
            : String(p.stage || "").startsWith("delivery")
              ? "Ảnh giao hàng"
              : "Bằng chứng");
        photos.push({
          label: stageText,
          at: formatTime(p.captured_at),
          url: p.url,
        });
      }
    }
    if (photos.length) {
      const photoSec = section("Ảnh chứng từ (" + photos.length + ")");
      const grid = document.createElement("div");
      grid.className = "cc-od-photos";
      for (const ph of photos) {
        const a = document.createElement("a");
        a.className = "cc-od-photo";
        a.href = ph.url;
        a.target = "_blank";
        a.rel = "noopener noreferrer";
        const img = document.createElement("img");
        img.src = ph.url;
        img.alt = ph.label;
        img.loading = "lazy";
        const cap = document.createElement("small");
        cap.textContent = ph.at && ph.at !== "—" ? ph.label + " · " + ph.at : ph.label;
        a.append(img, cap);
        grid.append(a);
      }
      photoSec.append(grid);
      frag.append(photoSec);
    }

    // 5. Lịch sử trạng thái đơn
    if (Array.isArray(detail.logs) && detail.logs.length) {
      const logSec = section("Lịch sử trạng thái (" + detail.logs.length + ")");
      const ul = document.createElement("ul");
      ul.className = "cc-od-logs";
      for (const log of detail.logs.slice(0, 12)) {
        const li = document.createElement("li");
        const top = document.createElement("div");
        top.className = "cc-od-log-top";
        const title = document.createElement("strong");
        title.textContent =
          log.title || statusMeta[log.status]?.label || log.status || "Cập nhật";
        const time = document.createElement("span");
        time.className = "mono";
        time.textContent = formatTime(log.created_at);
        top.append(title, time);
        li.append(top);
        if (log.description) {
          const desc = document.createElement("small");
          desc.textContent = log.description;
          li.append(desc);
        }
        ul.append(li);
      }
      logSec.append(ul);
      frag.append(logSec);
    }

    return frag;
  }

  return { renderLoading, renderError, renderDetail };
}
