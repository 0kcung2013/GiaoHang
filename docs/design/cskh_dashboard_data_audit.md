# Báo Cáo Khảo Sát Dữ Liệu Thực Tế — Trung Tâm Điều Hành CSKH (GiaoHang)

> **Mục đích tài liệu:** Tóm tắt 100% dữ liệu thật đang có trong hệ thống **GiaoHang (DATN)** (đối chiếu trực tiếp từ mã nguồn + truy vấn `SELECT` chỉ-đọc trên Supabase `DATN`, PostgreSQL 17.6, ngày khảo sát `27/11/2026`) để làm đầu vào thiết kế giao diện **Trung tâm điều hành CSKH** (dark/neon command center, bản đồ Việt Nam ở giữa, các panel KPI & phân tích hai bên) dùng **100% dữ liệu thật, không dữ liệu giả**.
>
> **Lưu ý bảo mật:** Tài liệu không chứa bí mật cấu hình hay thông tin cá nhân thật (PII).

---

## 1. Bối cảnh kiến trúc & Nguồn dữ liệu hiện có

- **Ứng dụng đích:** `apps/operations_web` (Flutter Web, role `support` = CSKH). Hiện đã có nền Digital Twin nhúng web tại `apps/operations_web/web/digital_twin/` kèm dữ liệu địa giới 34 tỉnh/thành ([provinces.js](../../apps/operations_web/web/digital_twin/provinces.js)) và bản đồ 3D vector OpenFreeMap.
- **Database chính:** Supabase PostgreSQL `17.6` (project `DATN`), **18 Edge Functions** đang `ACTIVE`.
- **Lưu trữ ngoài:**
  - **Cloudflare R2 (`cloudflare/r2_gateway`):** lưu lịch sử GPS nén theo `order_id` (retention 14 ngày) và ảnh nghiệp vụ/KYC (private bucket, đọc qua presigned URL). Bảng `driver_locations` đã bị xóa, không lưu chuỗi GPS trong Postgres.
  - **Upstash Redis:** đệm định vị & tìm tài xế gần nhất.
  - **Định tuyến/ETA:** OSRM public (`router.project-osrm.org`) + mô hình mô phỏng tốc độ tĩnh nội bộ (`delivery_eta_synthetic.mjs`). **Không có API thời tiết hoặc giao thông kẹt xe realtime.**
- **Realtime & Cron đang chạy thực tế:**
  - **Supabase Realtime (`supabase_realtime`)** đã bật trên **15 bảng**: `orders`, `drivers`, `order_status_logs`, `order_returns`, `order_messages`, `support_tickets`, `risk_reports`, `risk_report_events`, `risk_report_interventions`, `case_messages`, `notifications`, `driver_wallet_transactions`, `customer_wallet_transactions`, `driver_profile_change_requests`, `users`.
  - **6 `pg_cron` jobs đang hoạt động:** `driver-assignment-monitoring` (5 giây), `process-order-offer-timeouts` (5 giây), `driver-online-idle-timeout` (15 giây), `escalate-overdue-risk-triage` (1 phút), `escalate-overdue-case-management` (5 phút), `cleanup-expired-order-messages` (03:15 hàng ngày).

---

## 2. Danh sách thực thể & Số bản ghi thật

| Bảng | Mục đích | Các field chính (tên - kiểu) | Quan hệ chính | Số dòng thật |
| --- | --- | --- | --- | ---: |
| `public.orders` | Đơn giao hàng, tọa độ, hàng hóa, tài chính, ETA, giám sát | `id`, `tracking_code` (text), `status` (`order_status`), `pickup_lat/lng`, `delivery_lat/lng` (double), `pickup_address`/`delivery_address` (text), `service_type`, `payment_mode` (`cod`/`prepaid`), `payment_method`, `payment_status`, `delivery_fee`/`total_price` (numeric), `goods_value`/`cod_collection_amount`/`platform_fee_amount`/`driver_net_earning` (bigint), `item_category`, `item_name`, `item_weight_kg`, `cargo_details` (jsonb), `estimated_delivery_at`, `pickup_arrived_at`, `actual_picked_up_at`, `actual_delivered_at`, `cancelled_at`, `assignment_expires_at`, `delivery_eta` (jsonb), `driver_monitoring` (jsonb), `delivery_hold` (jsonb), `created_at` | FK `customer_id`, `driver_id`, `business_owner_id`, `created_by_user_id` → `users(id)` | **236** |
| `public.order_items` | Mặt hàng trong đơn | `id`, `order_id`, `name`, `quantity`, `price` | FK `order_id` → `orders(id)` | **168** |
| `public.order_status_logs` | Lịch sử chuyển trạng thái, hạn giao, giao muộn, từ chối/chuyển đơn | `id`, `order_id`, `status`, `title`, `description`, `logged_by`, `details` (jsonb), `created_at` | FK `order_id` → `orders(id)` | **1.356** |
| `public.order_returns` | Quy trình hoàn hàng sau sự cố | `id`, `order_id`, `risk_report_id`, `driver_id`, `status` (`approved`/`returning`/`returned`/`cancelled`), `destination_type`, `reason_code`, `fee_payer`, `customer_return_charge`, `driver_return_earning`, `approved_at`, `returned_at` | UNIQUE FK `order_id`, `risk_report_id` | **21** |
| `public.order_delivery_proofs` | Bằng chứng ảnh lấy/giao/trả hàng (URI `r2://` hoặc Storage) | `id`, `order_id`, `driver_id`, paths, `created_at` | FK `order_id` → `orders(id)` | **184** |
| `public.users` | Tài khoản 4 vai trò + hồ sơ khách doanh nghiệp | `id`, `email`, `full_name`, `phone`, `role` (`customer`/`driver`/`support`/`admin`), `customer_type` (`individual`/`business`), `business_name`, `business_tax_code`, `business_address`, `business_employee_mode`, `created_at` | PK `id` → `auth.users(id)` | **10** |
| `public.drivers` | Hồ sơ tài xế, KYC, trạng thái online, GPS cuối, khóa nhận đơn | `id`, `user_id`, `vehicle_type`, `license_plate`, `vehicle_brand_model`, `vehicle_color`, `is_available` (bool), `current_lat`/`current_lng`, `location_updated_at`, `rating`, `rating_count`, `total_deliveries`, `approval_status`, `acceptance_locked_until`, `dispatch_mode` (`nearby`/`area`/`destination`), `operating_area_id` | FK `user_id` → `users(id)`, `operating_area_id` → `driver_operating_areas(id)` | **4** |
| `public.driver_operating_areas` | Ranh giới địa lý hoạt động (PostGIS MultiPolygon) | `id`, `province_code`, `province_name`, `name`, `boundary` (MultiPolygon 4326), `enabled` | Bảng danh mục địa giới | **638** |
| `public.support_tickets` | Yêu cầu hỗ trợ CSKH & ticket giám sát tự động | `id`, `order_id`, `requester_id`, `assigned_to`, `risk_report_id`, `subject`, `message`, `resolution`, `status` (`open`/`in_progress`/`waiting_customer`/`waiting_admin`/`resolved`/`closed`), `priority` (`low`/`normal`/`high`), `first_response_at`, `response_due_at`, `escalated_at`, `resolved_at`, `created_at`, `updated_at` | FK `order_id`, `requester_id`, `assigned_to`, `risk_report_id` | **40** |
| `public.risk_reports` | Báo cáo sự cố / rủi ro đơn & hệ thống | `id`, `order_id`, `reported_by`, `assigned_to`, `scope` (`order`/`system`), `category` (9 loại), `severity` (`low`/`medium`/`high`/`critical`), `status` (7 trạng thái), `title`, `description`, `triage_due_at`, `first_response_at`, `response_due_at`, `escalated_at`, `created_at` | FK `order_id`, `reported_by`, `assigned_to` | **28** |
| `public.risk_report_interventions` | Trạng thái can thiệp đơn hàng đang giữ bởi sự cố | `risk_report_id`, `order_id`, `state`, `driver_id`, `decision_due_at`, `instruction`, `driver_released_at` | PK `risk_report_id`, FK `order_id` | **27** |
| `public.risk_report_events` / `evidence` | Audit trail sự cố & bằng chứng (ảnh, vị trí, bản chụp tin nhắn) | `event_type`, `from_status`, `to_status`; `evidence_type` (`photo`/`location`/`message`), `storage_path`, `latitude`/`longitude` | FK `risk_report_id`, `order_id` | **233** / **72** |
| `public.case_messages` | Hội thoại CSKH & ghi chú nội bộ (`public`/`internal`) | `id`, `ticket_id`, `risk_report_id`, `sender_id`, `sender_role_snapshot` (`customer`/`driver`/`support`/`admin`/`system`), `visibility`, `body`, `created_at` | FK đúng 1 trong `ticket_id` hoặc `risk_report_id` | **79** |
| `public.reviews` + `private.review_cases` | Đánh giá sao khách ↔ tài xế; kiểm duyệt đánh giá 1–3★ & kháng cáo | `reviews`: `order_id`, `direction`, `rating` (1–5), `comment`, `tags`. `review_cases`: `state`, `category`, `outcome`, `points`, `appeal_state`, `loss_amount` | FK `review_id` → `reviews(id)` → `orders(id)` | **28** / **1** |
| `public.business_memberships` / `audit` | Quan hệ chủ doanh nghiệp ↔ nhân viên dùng ví chung & audit | `owner_id`, `member_id`, `status` (`pending`/`active`/`declined`/`revoked`); `event_type`, `order_id`, `transaction_id` | FK `owner_id`, `member_id` | **1** / **11** |
| `public.driver_wallet_transactions` | Sổ cái ví tài xế (nạp VNPay/PayOS, COD, phí sàn, thu nhập, bồi hoàn) | `driver_id`, `order_id`, `transaction_type` (12 loại), `status`, `amount`, `available_delta`, `held_delta`, `provider`, `created_at` | FK `driver_id`, `order_id` | **216** |
| `public.customer_wallet_transactions` | Sổ cái ví khách/doanh nghiệp (hoàn COD, thanh toán ví, rủi ro) | `customer_id`, `order_id`, `risk_report_id`, `transaction_type`, `status`, `amount`, `available_delta`, `created_at` | FK `customer_id`, `order_id` | **81** |
| `public.notifications` + `private.system_announcements` | Thông báo người dùng & phát thông báo hàng loạt | `user_id`, `title`, `body`, `type`, `is_read`, `order_id`, `support_ticket_id`, `risk_report_id`, `review_case_id`, `system_announcement_id` | FK tới các thực thể liên quan | **1.156** / **2** |
| `public.account_control_events` | Nhật ký khóa/mở tài khoản (append-only) | `user_id`, `action` (`disable`/`adjust`/`release`), `disabled_until`, `reason`, `actor_id`, `actor_role` | FK `user_id`, `actor_id` | **0** |
| `public.order_payment_sessions`, `order_messages`, `driver_profile_change_requests`, `system_settings` | Phiên VNPay, chat đơn hàng, đổi hồ sơ tài xế, cấu hình hệ thống | — | — | **7** / **10** / **3** / **13** |

---

## 3. Hiện trạng theo 10 nhóm dữ liệu & Phân bố thực tế trong DB

| # | Nhóm dữ liệu | Hiện trạng | Dữ liệu thật đang có trong DB `DATN` | Cập nhật |
| --- | --- | :---: | --- | --- |
| 1 | **Đơn hàng** | **CÓ** | **236 đơn** (`23/05/2026` → `23/11/2026`). **Hôm nay (`27/11/2026`): 0**, 7 ngày: **4**, 30 ngày: **19**. Trạng thái: `delivered` **113**, `cancelled` **100**, `returned` **13**, `pending` **6**, `confirmed` **4**. Có **14 đơn giao trễ** (`actual_delivered_at > estimated_delivery_at`). Có `order_status_logs` ghi lịch sử & lý do. | Realtime (`orders`, `order_status_logs`) + Polling 30s |
| 2 | **Khu vực & Bản đồ** | **CÓ MỘT PHẦN** | **100% đơn (`236/236`) có đủ `pickup_lat/lng` & `delivery_lat/lng`**. Không có cột `province`/`district`/`region` trên `orders` — phải ghép từ tọa độ. Thực tế ghép qua `driver_operating_areas`: **Bình Dương: 158**, **TP.HCM: 37**, **Ngoài đa giác: 41**. Chưa có cột Bắc/Trung/Nam (tự map từ 34 tỉnh ở client). | Ghi lúc tạo đơn; ghép vùng khi đọc |
| 3 | **Tài xế / Shipper** | **CÓ** | **4 tài xế** (`3 approved`, `1 rejected`), **4/4 là `Xe máy`** (chưa có `Ô tô con`/`Xe tải`, không có `Xe đạp điện`). Điểm TB `4,70★`, tổng `113` lượt giao. Thời điểm khảo sát: `0` tài xế online. | GPS ~5s khi giao; cron idle 15s; Realtime + Polling 30s |
| 4 | **Cửa hàng / Đối tác** | **CÓ MỘT PHẦN** | Không có bảng `merchants` riêng; dùng `users(role='customer', customer_type='business')` (**2 doanh nghiệp**, **7 đơn doanh nghiệp** qua `orders.business_owner_id`, **1 membership**). Không có tọa độ cửa hàng riêng. | Lúc tạo/cập nhật |
| 5 | **Khách hàng** | **CÓ** | **4 khách hàng** (`2 business`, `1 individual`, `1 null`). Tra cứu được lịch sử đơn, khiếu nại, đánh giá (che PII: `09xx***123`). | Lúc tạo/cập nhật |
| 6 | **CSKH (trọng tâm)** | **CÓ MỘT PHẦN** | **40 `support_tickets`** (`21 open`, `18 resolved`, `1 closed`; **30/40** là ticket giám sát tự động `Giám sát:%`; **21** ticket mở quá hạn SLA). **28 `risk_reports`** (100% `resolved`, 100% `medium`; `contact_issue`: 22, `cargo_issue`: 3, `payment`: 1, `delivery_delay`: 1, `other`: 1). **79 `case_messages`**. **THIẾU:** cột kênh (`hotline`/`social`), cột `category` chuẩn trên `support_tickets`, và điểm CSAT riêng cho nhân viên CSKH. | **Realtime** (`support_tickets`, `risk_reports`, `case_messages`) + Cron SLA 5p |
| 7 | **Hàng hoá** | **CÓ** | `item_category` (6 mã chuẩn): `food` (**185**), `parcel` (**16**), `null` (**12**), `grocery` (**8**), `fragile` (**7**), `other` (**6**), `document` (**2**). Có `goods_value`, `cod_collection_amount`, `item_weight_kg` (NULL 79%). | Lúc tạo đơn |
| 8 | **Cảnh báo / Sự cố** | **CÓ MỘT PHẦN** | **Nội bộ CÓ mạnh:** `orders.driver_monitoring` (cron 5s phát hiện chưa xuất phát phút 5/8/10 & mất GPS phút 5/9/10), `risk_reports` + `risk_report_interventions`, quá hạn SLA CSKH, đơn chờ tài xế sắp hết hạn. **THIẾU hoàn toàn:** thời tiết (mưa) & kẹt xe realtime từ nguồn ngoài. | Cron 5s/1m/5m + Realtime |
| 9 | **Tài chính cơ bản** | **CÓ** | `orders` (`delivery_fee`, `total_price`, `cod_collection_amount`, `platform_fee_amount`, `driver_net_earning`), 2 bảng ví (`216` giao dịch tài xế, `81` giao dịch khách), `order_returns` (phí hoàn). Thanh toán thực tế: COD tiền mặt **211**, Ví **21**, VNPay **4**. | Atomic + Realtime ví |
| 10 | **Phân quyền CSKH** | **CÓ** | `users.role = 'support'` (**1 CSKH**, **1 Admin**). CSKH đọc được `orders`, `support_tickets`, `risk_reports`, `case_messages`, `order_returns`, `list_support_transactions`, `list_support_review_cases`, `support_digital_twin_snapshot`. Lưu ý: `case_management_dashboard()` và `admin_dashboard_stats()` hiện **khóa chỉ cho `admin`** — dashboard CSKH cần mở rộng 1 RPC chỉ-đọc riêng kiểm tra `role='support'`. | JWT + RLS + `account_enabled()` |

---

## 4. Các chỉ số có thể tính ngay từ dữ liệu thật

| Tên chỉ số | Công thức | Bảng / field nguồn | Độ khó | Realtime |
| --- | --- | --- | :---: | :---: |
| **Tổng đơn theo kỳ** (Hôm nay / 7N / 30N / Toàn bộ) | `COUNT(*)` lọc theo `created_at AT TIME ZONE 'Asia/Ho_Chi_Minh'` | `orders.created_at` | Dễ | Polling 30s / Realtime |
| **Đơn đang xử lý & Chờ tài xế** | Đếm theo nhóm `status` active (`assigned`/`picking_up`/`delivering`/`risk_hold`/`return_approved`/`returning`) và `driver_id IS NULL` | `orders.status`, `driver_id`, `assignment_expires_at` | Dễ | Đã có (30s) |
| **Tỷ lệ giao thành công (%)** | `COUNT(status='delivered') * 100 / NULLIF(COUNT(status IN ('delivered','cancelled','returned')), 0)` | `orders.status` | Dễ | Polling 30s |
| **Đơn trễ & Tỷ lệ đúng hạn (%)** | Trễ: `actual_delivered_at > estimated_delivery_at` (hoặc đang giao quá hạn). **Chỉ chia trên tập có `estimated_delivery_at IS NOT NULL`** | `orders.estimated_delivery_at`, `actual_delivered_at`, `status` | Dễ | Polling 30s |
| **Đơn hàng & Ticket theo giờ (0h–23h)** | `GROUP BY extract(hour FROM created_at AT TIME ZONE 'Asia/Ho_Chi_Minh')` | `orders.created_at`, `support_tickets.created_at` | Dễ | Polling 30–60s |
| **Đội xe hoạt động** (Online / Sẵn sàng / Đang giao / Bị khóa) | Từ `drivers` (`approval_status='approved'`, `is_available`, `location_updated_at >= now()-3m`, `acceptance_locked_until`) + `orders` active | `drivers.*`, `orders.driver_id` | Dễ | Đã có (30s) |
| **Ticket CSKH đang mở / Quá hạn SLA / FRT TB** | Lọc bỏ thông báo tự động (`isAutomaticMonitoringNotice`); đếm `open`/`in_progress`, `first_response_at IS NULL AND response_due_at < now()`, `AVG(first_response_at - created_at)` | `support_tickets.*` | Dễ | **Realtime** |
| **Sự cố rủi ro & Kiểm duyệt đánh giá 1–3★** | Đếm theo `risk_reports.status`, `category`, `severity`; `private.review_cases.state`; điểm TB `reviews.rating` | `risk_reports`, `reviews`, `private.review_cases` | Dễ | **Realtime** (`risk_reports`) |
| **Top 5 loại hàng / Top 5 nhóm sự cố** | `GROUP BY orders.item_category` hoặc `GROUP BY risk_reports.category` | `orders.item_category`, `risk_reports.category` | Dễ | Polling 60s |
| **Cơ cấu phương thức thanh toán / Cơ cấu hồ sơ CSKH / Cơ cấu loại xe** | `GROUP BY payment_mode+payment_method` / nhóm hồ sơ CSKH / `drivers.vehicle_type` (chuẩn hóa) | `orders`, `support_tickets`, `risk_reports`, `drivers` | Dễ | Polling 30–60s |
| **Mật độ bản đồ & Top khu vực** | Ghép `orders.pickup_lat/lng` vào 34 tỉnh (`provinces.js`) hoặc khu vực `driver_operating_areas` | `orders.pickup_lat/lng`, `support_tickets.order_id` | Trung bình | Đã có (30s) |
| **Luồng cảnh báo trực tiếp nội bộ** | Gộp sự kiện thật: mất GPS / chậm xuất phát (`driver_monitoring`), quá hạn SLA (`support_tickets`/`risk_reports`), rủi ro `high`/`critical`, đơn chờ sắp hết hạn | `orders.driver_monitoring`, `support_tickets`, `risk_reports` | Trung bình | **Hybrid** (Realtime + Polling) |

---

## 5. Khoảng trống, Rủi ro & Ràng buộc BẮT BUỘC cho thiết kế UI

1. **Ràng buộc dữ liệu thực tế cần xử lý trong UI (rất quan trọng):**
   - **Hôm nay có `0` đơn** (dữ liệu thật gần nhất ngày `23/11/2026`, tổng `236` đơn) → **UI bắt buộc có bộ chọn khung thời gian** (`Hôm nay` | `7 ngày` | `30 ngày` | `Toàn bộ`, khuyến nghị mặc định `30 ngày` hoặc `Toàn bộ` kèm nhãn rõ ràng) và có **empty state** sạch khi khung `Hôm nay` bằng `0`.
   - **Phân bố địa lý tập trung cục bộ** (Bình Dương `158`, TP.HCM `37`, ngoài đa giác `41`) → Bản đồ Việt Nam toàn quốc vẫn giữ đẹp nhưng **cần hỗ trợ zoom/focus nhanh vào vùng có dữ liệu (Đông Nam Bộ / TP.HCM – Bình Dương)** và hiển thị rõ nhóm *Ngoài địa giới / Chưa có tọa độ* để không bị trống trải. Lưu ý đồng nhất tên tỉnh giữa `driver_operating_areas` (cũ, có Bình Dương riêng) và `provinces.js` (34 tỉnh mới, đã gộp Bình Dương vào TP.HCM).
   - **4/4 tài xế đều là `Xe máy`** → Nếu vẽ Donut "Cơ cấu loại xe" thì 100% là 1 màu. **Nên cho phép chuyển đổi hoặc ưu tiên Donut cho "Cơ cấu hồ sơ CSKH / Nhóm sự cố" hoặc "Phương thức thanh toán"** (COD 211 / Ví 21 / VNPay 4) để biểu đồ trực quan hơn, hoặc chỉ hiển thị loại xe khi có >1 loại.
   - **Tỷ lệ NULL ở cột mới:** `estimated_delivery_at` NULL `77%` (`182/236`), `item_weight_kg` NULL `79%` (`187/236`) → Mọi chỉ số "Đúng hạn / Trễ" phải hiển thị chú thích cỡ mẫu (vd: `14/54 đơn có hạn giao`).
   - **30/40 `support_tickets` là thông báo giám sát tự động** (`Giám sát:%`) → UI cần tách rõ **Hồ sơ cần CSKH xử lý** với **Nhật ký giám sát tự động**, tránh làm nhiễu số lượng việc tồn và làm lệch chỉ số FRT.
2. **Dữ liệu KHÔNG có (không được vẽ giả lên UI):**
   - Không có cảnh báo **mưa/thời tiết** hay **kẹt xe realtime** → thay bằng **Cảnh báo vận hành nội bộ** (Mất GPS, Chậm xuất phát, Quá hạn SLA, Rủi ro đơn, Đơn chờ hết hạn).
   - Không có **CSAT nhân viên CSKH** → dùng **Điểm đánh giá giao hàng TB (`reviews.rating`, hiện `4,45★`)** + **Tỷ lệ phản hồi đúng hạn SLA CSKH**.
   - Không có **Kênh tiếp nhận (`hotline`/`social`)** và không có **Xe đạp điện**.
3. **Chất lượng dữ liệu & Hiệu năng:**
   - Chuẩn hóa `vehicle_type` (cũ tiếng Anh vs mới tiếng Việt) và xử lý mojibake UTF-8 cũ (`repairUtf8Mojibake`).
   - Toàn bộ ngày/giờ quy đổi `Asia/Ho_Chi_Minh` (GMT+7).
   - Cần thêm **1 RPC chỉ-đọc** cho role `support` (kiểm tra `role='support'` & `account_enabled`) và nên thêm index `orders(created_at DESC)` khi dữ liệu lớn.
4. **Bảo mật hiển thị (PII):**
   - Trên màn hình điều hành tổng quan: **chỉ hiển thị** `tracking_code`, mã ngắn tài xế (`TX-xxxx`), khu vực/tỉnh, trạng thái, SLA. **Không hiển thị công khai** SĐT, email, địa chỉ nhà chi tiết, CCCD/KYC hay số dư ví; chỉ mở chi tiết khi bấm vào đúng hồ sơ.
   - *(Ghi chú bảo mật DB ngoài phạm vi UI: bảng hệ thống PostGIS `public.spatial_ref_sys` đang tắt RLS — để kỹ sư DB tự quyết định xử lý riêng.)*

---

## 6. ĐỀ XUẤT DỮ LIỆU CHO DASHBOARD CHÍNH (Bản đồ bố cục cho thiết kế UI)

| Chỉ số / Thành phần | Nguồn dữ liệu thật | Khả thi | Đề xuất vị trí hiển thị |
| --- | --- | :---: | --- |
| Bộ lọc khung thời gian (`Hôm nay` / `7 ngày` / `30 ngày` / `Toàn bộ`) + Đồng hồ GMT+7 + Nút Làm mới & Toàn màn hình | `now() AT TIME ZONE 'Asia/Ho_Chi_Minh'` | ✅ | **Thanh tiêu đề trên cùng (Top HUD bar)** |
| Tổng đơn (theo kỳ chọn) | `orders.created_at` (tổng hiện có: `236`) | ✅ | **KPI trên cùng (Thẻ 1)** |
| Đang xử lý / Chờ tài xế (hoặc Hồ sơ CSKH đang mở) | `orders.status`, `support_tickets.status` | ✅ | **KPI trên cùng (Thẻ 2)** |
| Tỷ lệ giao thành công (%) hoặc Đúng hạn giao (%) | `orders.status`, `actual_delivered_at`, `estimated_delivery_at` | ✅ | **KPI trên cùng (Thẻ 3)** |
| Đơn trễ & Hồ sơ quá hạn SLA / Rủi ro | `orders` trễ (`14`), `support_tickets` quá hạn SLA, `risk_reports` | ✅ | **KPI trên cùng (Thẻ 4)** |
| Tổng quan nguồn lực (`Tài xế duyệt` / `Khách doanh nghiệp` / `Nhân sự CSKH`) | `drivers` (`3`), `users(customer_type='business')` (`2`), `users(role='support')` (`1`) | ⚠️ | **Cột trái — Panel trên (Tổng quan)** |
| Biểu đồ Đơn hàng & Hồ sơ CSKH theo giờ (0h–23h) | `orders.created_at`, `support_tickets.created_at` (GMT+7) | ✅ | **Cột trái — Panel giữa (Spline/Area Chart)** |
| Top khu vực nhiều đơn / hồ sơ nhất (click để lọc bản đồ) | `orders.pickup_lat/lng` ghép 34 tỉnh (`provinces.js`) | ✅ | **Cột trái — Panel dưới (Ranked Bars)** |
| Bản đồ Việt Nam 34 tỉnh + lọc Miền Bắc/Trung/Nam + chuyển lớp (`Đơn hàng` / `Tài xế` / `Hồ sơ CSKH`) + zoom nhanh vùng có dữ liệu | `support_digital_twin_snapshot` + `provinces.js` + ánh xạ 3 miền | ⚠️ | **Khu vực trung tâm (Bản đồ chính)** |
| Danh sách Đơn hàng & Hồ sơ CSKH thời gian thực (bấm dòng để mở drawer xử lý nhanh / xem hành trình GPS R2) | `orders`, `support_tickets`, `risk_reports` (đã che PII) | ✅ | **Dưới bản đồ — Trái (Bảng realtime)** |
| Cảnh báo trực tiếp nội bộ (`Mất GPS`, `Chậm xuất phát`, `Quá hạn SLA`, `Sự cố rủi ro`, `Đơn chờ sắp hết hạn`) | `orders.driver_monitoring`, `support_tickets`, `risk_reports` | ✅ | **Dưới bản đồ — Phải (Alert feed)** |
| Cảnh báo thời tiết (mưa) & kẹt xe realtime từ bên ngoài | Không có API nguồn | ❌ | **Loại bỏ** (không vẽ giả) |
| Thanh trạng thái đơn hàng (`Chờ nhận` / `Đang giao` / `Đã giao` / `Trễ` / `Huỷ & Hoàn`) | `orders.status`, `estimated_delivery_at`, `order_returns` | ✅ | **Cột phải — Panel trên (5–6 Badge trạng thái)** |
| Cơ cấu sự cố rủi ro / hồ sơ CSKH *(có nút chuyển sang Cơ cấu phương tiện / Thanh toán)* | `risk_reports.category`, `support_tickets`, `orders.payment_mode`, `drivers.vehicle_type` | ✅ | **Cột phải — Panel giữa (Donut Chart)** |
| Top 5 loại hàng hóa (`Đồ ăn`, `Bưu kiện`, `Tạp hóa`, `Dễ vỡ`, `Tài liệu`) | `orders.item_category` (`food`: 185, `parcel`: 16, `grocery`: 8, `fragile`: 7, `document`: 2) | ✅ | **Cột phải — Panel dưới (Bar/Column Chart)** |
| Điểm đánh giá giao hàng TB (`4,45★`) & Ca 1–3★ chờ kiểm duyệt | `reviews.rating` (`customer_to_driver`), `private.review_cases` | ⚠️ | **Phụ trợ trên Cột phải hoặc KPI phụ** *(ghi rõ là điểm đánh giá giao hàng, không phải CSAT nhân viên)* |
