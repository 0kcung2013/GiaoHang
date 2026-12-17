# DATN — Hệ thống Giao Hàng Thông Minh

## Architecture Decision

Project là **một monorepo với ba Flutter app** dùng chung Supabase và các package nền tảng:

- `apps/customer_app`: Customer, phát hành Android/iOS; đăng nhập/đăng ký khách hàng riêng.
- `apps/driver_app`: Driver, phát hành Android/iOS; đăng nhập và đăng ký KYC tài xế riêng.
- `apps/operations_web`: Support (CSKH) + Admin, phát hành Web.

Không tách thành nhiều repository và không sao chép models/design tokens giữa các app.

## Mô tả Project
Ứng dụng giao hàng gồm 4 giao diện: khách hàng đặt đơn, tài xế nhận & giao hàng, Support (CSKH) tra cứu/xử lý yêu cầu, admin quản lý hệ thống. Tích hợp bản đồ thực tế và thuật toán tối ưu route giao hàng.

## Kiến trúc Hệ thống
```
GiaoHang/
├── apps/
│   ├── customer_app/      # Customer, Android/iOS
│   ├── driver_app/        # Driver, Android/iOS
│   └── operations_web/    # Support + Admin, Web
├── packages/
│   ├── giaohang_mobile/   # Nghiệp vụ, UI, assets dùng chung hai app mobile
│   ├── giaohang_config/   # Runtime config dùng chung
│   ├── giaohang_design/   # Design tokens dùng chung
│   ├── giaohang_domain/   # Domain models dùng chung
│   └── giaohang_storage/  # R2 client và object reference dùng chung
├── supabase/              # migrations và Edge Functions dùng chung
├── AGENTS.md
├── DESIGN.md
├── README.md
└── ROADMAP.md
```

## Tech Stack
- **Frontend**: Flutter (Dart) — đa nền tảng Android/iOS/Web
- **Backend**: Supabase (PostgreSQL + Realtime + Auth + Storage)
- **Bản đồ**: flutter_map + OpenStreetMap (tiles)
- **Routing API**: OSRM (Open Source Routing Machine) — miễn phí
- **Thuật toán**: VRP (Vehicle Routing Problem) / Nearest Neighbor + 2-opt
- **State Management**: Riverpod preferred. Không thêm Bloc nếu chưa có lý do rõ ràng.
- **Realtime**: Supabase Realtime (WebSocket) cho tracking tài xế

## Commands
```bash
flutter pub get                                      # Cài dependencies toàn workspace
cd apps/customer_app                                 # App khách hàng (hoặc ../driver_app)
flutter analyze && flutter test && flutter run       # Analyze/test/chạy app đã chọn
cd ../operations_web                                # Vào Operations Web
flutter analyze && flutter run -d chrome             # Analyze/chạy Support/Admin
flutter build web                                    # Build Operations Web
```

## Database Schema (Supabase)

### Bảng chính
- **users** — id, email, full_name, phone, role (customer/driver/support/admin), avatar_url, created_at
- **drivers** — id, user_id, vehicle_type, license_plate, vehicle_brand_model, vehicle_color, is_available, current_lat, current_lng, rating, total_deliveries, approval_status, verified_at, submitted_at, rejection_reason, KYC fields (id_card_*, driver_license_*, vehicle_photo_url), updated_at
- **orders** — id, customer_id, driver_id, status, pickup_address, pickup_lat, pickup_lng, delivery_address, delivery_lat, delivery_lng, total_price, note, created_at, driver_monitoring (JSON trạng thái giám sát do server quản lý)
- **order_items** — id, order_id, name, quantity, price
- **case_messages** — hội thoại CSKH/báo cáo rủi ro và ghi chú nội bộ; mỗi dòng thuộc đúng một `ticket_id` hoặc `risk_report_id`, phân quyền theo `visibility`.
- **risk_report_evidence** — bằng chứng báo cáo rủi ro: ảnh (`photo`), vị trí (`location`) hoặc bản chụp tin nhắn đơn hàng (`message`). File ảnh nằm trên R2; bảng giữ tham chiếu và dữ liệu nghiệp vụ.
- `driver_locations` đã được xóa ngày 2026-10-09 sau khi xác nhận toàn bộ GPS cũ quá 14 ngày. Không tạo lại bảng hoặc dùng làm fallback.

### Enums
- order status: `pending` → `confirmed` → `assigned` → `picking_up` → `delivering` → `delivered` | `cancelled`
- driver status: `available`, `busy`, `offline`

## Tính năng theo Priority

### 🔴 Phase 1 — Core (Tháng 1-2)
- [ ] Auth: đăng ký / đăng nhập theo role
- [ ] Customer: đặt đơn hàng, chọn địa chỉ trên bản đồ
- [ ] Driver: xem danh sách đơn, nhận đơn
- [ ] Admin: xem danh sách đơn, quản lý tài xế
- [ ] flutter_map hiển thị bản đồ cơ bản

### 🟡 Phase 2 — Map & Routing (Tháng 3-4)
- [ ] Hiển thị route trên bản đồ (OSRM)
- [ ] Realtime tracking vị trí tài xế
- [ ] Customer: theo dõi đơn hàng trên bản đồ
- [ ] Driver: navigation từng bước
- [ ] Thuật toán phân công đơn tự động (nearest driver)

### 🟢 Phase 3 — Optimization (Tháng 5-6)
- [ ] Thuật toán VRP tối ưu route nhiều đơn / ngày
- [ ] Admin: dashboard thống kê, báo cáo
- [ ] Notification (đơn mới, trạng thái thay đổi)
- [ ] Rating tài xế
- [ ] Lịch sử đơn hàng
- [ ] Tối ưu hiệu năng, fix bugs, viết báo cáo

## Map & Routing Notes
- Dùng `flutter_map` package (không phải google_maps_flutter) — hỗ trợ Web + Android + iOS
- Tile server: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`
- Routing: gọi OSRM public API `https://router.project-osrm.org/route/v1/driving/{coords}`
- Encode polyline từ OSRM response rồi vẽ lên bản đồ bằng `Polyline` layer
- Tài xế gửi vị trí lên Supabase mỗi 5 giây khi đang giao hàng

## Thuật toán VRP
- Input: danh sách đơn hàng (tọa độ), danh sách tài xế (vị trí hiện tại)
- Output: phân công tài xế → đơn hàng + thứ tự giao tối ưu
- Approach: Nearest Neighbor Heuristic → cải thiện bằng 2-opt
- Constraint: mỗi tài xế có capacity giới hạn, thời gian làm việc

## Supabase MCP
Project đã kết nối Supabase MCP — có thể dùng AI để:
- Tạo/sửa bảng trực tiếp
- Viết RLS policies
- Query data kiểm tra
- Tạo Edge Functions nếu cần

Trong phạm vi tính năng người dùng đã chấp thuận, được tạo bảng Supabase mới để lưu dữ liệu nếu thật sự cần theo Database Change Rules bên dưới, cùng migration, indexes, constraints, RLS và RPC cần thiết để sử dụng an toàn; không phải xin lại quyền chỉ vì cần bảng mới. Các thay đổi ngoài phạm vi đã duyệt, thay đổi phá vỡ dữ liệu/hợp đồng hiện có hoặc Edge Functions vẫn cần được hỏi và chấp thuận riêng.

## Database Change Rules

- Ưu tiên tái sử dụng bảng, cột, RPC, view và luồng dữ liệu hiện có trước khi đề xuất cấu trúc mới.
- Không tạo bảng mới chỉ để phục vụ một màn hình, tab hoặc trạng thái UI.
- Được tạo bảng mới khi dữ liệu thực sự có vòng đời, quan hệ, quyền truy cập hoặc yêu cầu audit độc lập mà các bảng hiện có không đáp ứng hợp lý, trong phạm vi tính năng đã được người dùng duyệt.
- Trước khi tạo bảng mới, phải nêu rõ vì sao không thể mở rộng hoặc tái sử dụng cấu trúc hiện tại.
- Bảng mới phải có migration lưu trong repository, constraints/indexes phù hợp, RLS và quyền truy cập tối thiểu, kiểm tra tập trung và tài liệu setup/deploy. Không tạo bảng chỉ để né việc hiểu mô hình dữ liệu hiện tại.
- Không bổ sung database hoặc dịch vụ lưu trữ thứ hai nếu chưa có số liệu dung lượng/hiệu năng chứng minh là cần thiết và chưa được chấp thuận riêng.

### Phạm vi doanh nghiệp và ví chính đã duyệt

- Người dùng đã chấp thuận backend theo `docs/proposals/business_owner_wallet.md`: quan hệ lời mời/thành viên, thông tin chủ doanh nghiệp và người tạo trên đơn, nhật ký đối chứng, RPC/RLS thanh toán và hoàn tiền dùng sổ ví hiện có.
- Được tạo các bảng thật sự cần cho quan hệ thành viên và audit, bổ sung fields/migrations/RPC/RLS liên quan trong phạm vi này; không cần hỏi lại cùng nội dung đã duyệt.
- Nhân viên chọn cách thanh toán và tạo đơn theo luồng hiện tại, không thêm bước chủ duyệt từng đơn. Khoản thanh toán bằng ví của đơn doanh nghiệp dùng ví doanh nghiệp; nhân viên không có quyền nạp/rút/chuyển/điều chỉnh ví chủ.
- Onboarding nhân viên đã duyệt: ba lựa chọn Cá nhân / Chủ doanh nghiệp / Nhân viên doanh nghiệp. Nhân viên mới chỉ vào màn lời mời (kèm hỗ trợ/đăng xuất/chọn lại trước khi tham gia); chấp nhận membership thành công mới mở luồng sử dụng. Lưu lựa chọn trên users, không coi lựa chọn UI là quyền thành viên; backend chặn tạo đơn khi đang chờ. Không chuyển hàng loạt tài khoản cũ.
- Không chuyển hàng loạt đơn cá nhân cũ thành đơn doanh nghiệp; không chia sẻ PIN chủ, không xóa lịch sử khi thu hồi thành viên. Giữ các giới hạn riêng của GPS/R2 và các phạm vi khác bên dưới.

## Delivery Monitoring / Violation Scope

- Điểm vi phạm chỉ có hiệu lực trong 14 ngày (2 tuần) tính từ thời điểm phát sinh.
- Đánh giá xấu tạo điểm chờ xác minh; không tự động kết luận lỗi tài xế hoặc tự động khóa tài khoản từ đánh giá.
- Ngoại lệ giao muộn được người dùng duyệt ngày 2026-10-02: 3 đơn hoàn tất quá hạn trong 2 giờ gần nhất tự khóa nhận đơn mới 30 phút. Dùng hạn do backend cấp, giờ server và nhật ký hiện có; mỗi đơn tính một lần và không dùng lại các đơn đã kích hoạt khóa. Không khóa tài khoản đăng nhập hoặc gián đoạn đơn đang giao. Đây là cửa sổ riêng 2 giờ, không dùng cửa sổ điểm vi phạm 14 ngày.
- Việc xác nhận, miễn hoặc điều chỉnh điểm thuộc quyền CSKH/Admin và phải có audit trail.
- Giới hạn từ chối lời mời được người dùng duyệt ngày 2026-10-09, mở rộng ngày 2026-10-11: chuyển đơn thành công hoặc bỏ qua đến hết thời gian nhận đều tính là từ chối; 4 đơn khác nhau trong 30 phút gần nhất tự khóa nhận đơn mới 30 phút. Nhận đơn xen giữa không xóa lượt; thao tác lỗi và xử lý lại cùng lời mời không cộng thêm lượt. Dùng giờ server, nhật ký và `drivers.acceptance_locked_until` hiện có; mỗi đơn tính một lần và không dùng lại đơn đã kích hoạt khóa. Chỉ khóa nhận đơn mới, giữ đăng nhập và đơn đang giao; cửa sổ này độc lập với giao muộn và điểm vi phạm 14 ngày.
- Giám sát phân công được người dùng duyệt ngày 2026-10-11: 5 phút chuẩn bị nằm trong 10 phút đầu sau nhận đơn; chưa xuất phát thì nhắc phút 5, cảnh báo phút 8, thu hồi phút 10 nếu chưa nhận hàng. Đã xuất phát hoặc đến điểm lấy thì kết thúc bộ đếm chưa xuất phát; dừng sau đó không khởi động lại bộ đếm này. Xuất phát dùng hai mẫu GPS hợp lệ cách nhau ít nhất 10 giây, dịch chuyển ≥100m sau trừ sai số.
- Mất GPS hợp lệ liên tục: nhắc phút 5, cảnh báo phút 9, xử lý phút 10 bằng giờ server và cron. Trước nhận hàng thì thu hồi cùng đơn về tìm tài xế mới 15 phút, loại tài xế cũ khỏi lời mời của đơn đó, hoàn phần giữ COD đúng một lần và xóa ETA/hạn của phân công cũ. Sau nhận hàng hoặc có bằng chứng/yêu cầu bàn giao, chỉ tạo hồ sơ CSKH và giữ người giữ hàng. Thu hồi giám sát không tính vào từ chối, điểm vi phạm hoặc tự khóa nhận đơn.
- Tái sử dụng support_tickets, case_messages, notifications và order_status_logs cho sự cố giám sát; khách/tài xế có hồ sơ riêng. CSKH đọc đúng liên hệ người yêu cầu cũ và giữ được hội thoại sau phân công lại; tác giả `system` chỉ thuộc case_messages. Không bật hồi tố cho phân công tồn tại trước rollout. SQL và bổ sung mẫu GPS mới định kỳ đã được người dùng chấp thuận riêng; không tạo bảng mới hoặc đổi RLS/pipeline R2.
- Phạm vi huấn luyện lại LightGBM (cập nhật theo chấp thuận ngày 2026-12-17):
  - **Mô hình thời gian lấy hàng (Pickup Duration):** được phép sử dụng dữ liệu hai mốc xác nhận lấy hàng (`arrived_at`, `collected_at`) trong `private.warehouse_pickup_samples` để huấn luyện và cập nhật định kỳ mô hình LightGBM thống nhất, lưu phiên bản và rollback trong `private.pickup_duration_models`. Luồng ETA mới không dùng hồi quy tuyến tính; mặc định 5 phút cho địa điểm chưa đủ dữ liệu, chưa được hỗ trợ hoặc khi mô hình lỗi. Giữ nguyên hai kho mẫu (`warehouse_1`, `warehouse_2`) phục vụ bảo vệ đồ án.
  - **Không sử dụng lịch sử GPS để huấn luyện bất kỳ mô hình LightGBM nào**, không đổi pipeline GPS/R2 và không thêm mô hình dự đoán thời gian di chuyển thứ hai.
  - **Mô hình vận tốc từng đoạn v3 (chấp thuận ngày 2026-12-18):** được huấn luyện lại LightGBM vận tốc từng đoạn theo `docs/proposals/eta_effective_speed_v3.md`: nhãn vận tốc hành trình gồm thời gian chờ trung bình giả định ở đèn tín hiệu, nút giao và đầu/cuối chặng; thêm đặc trưng độ gần điểm dừng; vận tốc tối thiểu 5 km/h. Vẫn là một mô hình, dữ liệu mô phỏng trên đường OSM; giữ ETA v11, mô hình lấy hàng, phân công và giả lập xe chạy theo `speed_profile`. Triển khai Edge Functions vẫn cần hỏi riêng.
- Trong phạm vi hiện tại, lịch sử GPS chỉ được lưu để phát lại hành trình, đối chiếu sự cố và lập báo cáo khi cần.

### GPS Storage Architecture

- Supabase giữ dữ liệu nghiệp vụ và vị trí mới nhất trong `drivers`; `orders.driver_monitoring` giữ neo nhận đơn và mẫu hợp lệ mới nhất để giám sát phân công, không chứa chuỗi GPS. Không ghi thêm lịch sử GPS mới vào PostgreSQL/Supabase Storage.
- Lịch sử GPS chính được đóng gói theo `order_id` và lưu trong Cloudflare R2 ở định dạng nén, với object key xác định được từ mã đơn để không cần thêm bảng metadata chỉ nhằm lưu đường dẫn file.
- Không upload một object cho từng điểm GPS. Phải buffer rồi ghi theo chunk hoặc ghi một file hoàn chỉnh khi kết thúc đơn để giảm số thao tác lưu trữ.
- Object GPS mặc định hết hạn sau 14 ngày bằng lifecycle rule. Không giữ dữ liệu quá hạn chỉ để phục vụ huấn luyện mô hình.
- `driver_locations` đã được loại bỏ; không dùng PostgreSQL làm fallback ghi lịch sử mới khi R2 không khả dụng.
- R2 access key/secret chỉ tồn tại ở server-side worker/function secrets, không đưa xuống Flutter client và không commit vào Git.
- Việc tạo Cloudflare account, bucket, Worker, secrets hoặc thay đổi pipeline GPS cần được hỏi và chấp thuận riêng trước khi thực hiện.

### Image / Media Storage Architecture

- Ảnh upload mới (ảnh hàng hóa, bằng chứng giao/nhận/trả hàng, bằng chứng báo cáo rủi ro, avatar, KYC và hồ sơ thay đổi tài xế) ưu tiên lưu trên Cloudflare R2 thay vì Supabase Storage.
- Dùng bucket private; không bật public `r2.dev` cho ảnh nghiệp vụ hoặc KYC. Client chỉ upload/download bằng presigned URL có thời hạn ngắn do server-side Worker cấp sau khi kiểm tra Supabase JWT và quyền trên đối tượng nghiệp vụ.
- Tái sử dụng các cột URL/path hiện có bằng cách lưu object key hoặc URI ổn định dạng `r2://bucket/key`; không lưu presigned URL hết hạn vào database và không tạo bảng metadata mới nếu chưa thực sự cần.
- Phân tách prefix theo loại dữ liệu và chủ sở hữu, ví dụ `orders/{order_id}/cargo/`, `orders/{order_id}/proofs/`, `risk-reports/{report_id}/`, `drivers/{driver_id}/kyc/` và `users/{user_id}/avatars/`.
- Giới hạn MIME type, dung lượng và số lượng ảnh theo từng loại; ưu tiên chuyển ảnh thông thường sang WebP trước khi upload nhưng không làm giảm chất lượng tài liệu KYC đến mức khó xác minh.
- Ảnh cũ trong Supabase Storage vẫn phải đọc được trong giai đoạn chuyển đổi. Không xóa hoặc di chuyển hàng loạt khi chưa có migration plan, kiểm tra đối soát và chấp thuận riêng.
- Retention 14 ngày chỉ áp dụng cho GPS. Thời hạn lưu ảnh KYC, bằng chứng giao hàng và bằng chứng khiếu nại phải được xác định riêng theo nghiệp vụ; không tự động xóa theo lifecycle của GPS.
- Việc tạo R2 media bucket, Worker cấp presigned URL, secrets hoặc migration file ảnh cần được hỏi và chấp thuận riêng trước khi thực hiện.

## Conventions
- Đặt tên file: `snake_case.dart`
- Đặt tên class: `PascalCase`
- Mỗi feature có thư mục riêng: `features/orders/`, `features/map/`, `features/auth/`
- Model class có `fromJson` / `toJson`
- Không hardcode string — dùng constants
- Comment bằng tiếng Việt hoặc tiếng Anh đều được

## File Responsibility / God File Rules

- Do not create God files.
- One screen file should mainly own `Scaffold`, top-level layout, navigation entry points, and provider wiring.
- Do not put all UI, state handling, dialogs, cards, formatters, filters, and actions into one screen file.
- Extract reusable UI into `widgets/` folders.
- Extract formatting/date/currency/status helpers into `utils/` folders.
- Extract dialogs into `dialogs/` folders or separate widget files.
- Extract filter/tab state helpers when they grow beyond trivial local state.
- Không để một file chứa quá nhiều phần độc lập như UI, state orchestration, dialogs, data access, formatters và business rules không liên quan chặt chẽ.
- Chỉ đề xuất tách file khi thay đổi làm xuất hiện thêm trách nhiệm độc lập, làm giảm tính kết dính hoặc khiến việc kiểm thử/bảo trì khó khăn.
- Trước khi mở rộng một file, kiểm tra trách nhiệm hiện có; nếu cần tách thì chọn ranh giới nghiệp vụ hoặc component có ý nghĩa.

## Handoff / Setup Documentation

- Từ 2026-10-29, thiết kế và triển khai theo hướng có thể bàn giao cho người khác.
- Với thay đổi tính năng, cập nhật tài liệu đi kèm về nghiệp vụ, cấu hình mặc định,
  dependencies, migration/deploy, tên biến môi trường hoặc secrets, cách setup,
  kiểm tra và xử lý sự cố. Không ghi giá trị secret vào tài liệu.
- Phân biệt rõ phần đã tự động hóa, phần cần vận hành thiết lập, giới hạn thực tế
  và cách khôi phục an toàn; không mô tả tính năng chưa làm như đã hoàn thành.
- Phí sàn thực thu: xem `docs/handoff/platform_fee_collection.md`.

## Verification / Test Scope

- Chỉ chạy test và analyze tập trung cho feature, package hoặc file vừa sửa.
- Không chạy toàn bộ test suite, build toàn app, hoặc kiểm tra end-to-end sau mỗi thay đổi nhỏ.
- Gộp các thay đổi liên quan rồi mới chạy một lượt kiểm tra tập trung để tránh lặp lại thời gian khởi động Flutter.
- Chỉ chạy full test suite hoặc build phát hành khi người dùng yêu cầu rõ, hoặc khi thay đổi có ảnh hưởng xuyên toàn hệ thống; nếu cần, báo trước lý do.
- Khi báo cáo kết quả, nêu rõ những test đã chạy và phần nào chưa chạy.

Recommended customer order structure:

```text
packages/giaohang_mobile/lib/features/customer/screens/order/
├── order_screen.dart
├── widgets/
├── dialogs/
├── utils/
└── models/
```

Recommended customer tracking structure:

```text
packages/giaohang_mobile/lib/features/customer/screens/tracking/
├── tracking_screen.dart
├── widgets/
├── dialogs/
├── utils/
└── models/
```

## Lưu ý quan trọng
- SDK constraint: `^3.9.0` (Dart 3.9.0 / Flutter 3.35.1)
- Min Android SDK: 21
- Supabase URL và anon key lưu trong `.env` — không commit lên Git
- RLS phải bật cho tất cả bảng trước khi deploy

Current runtime note: ba app đọc Supabase URL/anon key từ `packages/giaohang_config/lib/src/supabase_constants.dart`. Việc chuyển sang `.env` là cleanup riêng trong tương lai; không đổi runtime config trong Phase 1.


## Thiết kế UI theo vai trò

- Quy ước trình bày trong `DESIGN.md` và `docs/design/visual_first_ui.md` áp dụng
  cho Customer, Driver và UI dùng chung của hai app mobile. Với màn mới hoặc
  thay đổi lớn trong phạm vi này, dùng skill `giaohang-flutter-ui`.
- CSKH và Admin trong `apps/operations_web` được chọn phong cách, theme, token,
  bố cục và mật độ dữ liệu theo tác vụ. Digital Twin Dashboard có thể dùng
  bản đồ, hàng đợi, dòng sự kiện và hồ sơ đặt cạnh nhau khi cần đối chiếu.
  Hai tài liệu thiết kế mobile là nguồn tham khảo tùy chọn cho Operations Web.
- Chọn sửa trực tiếp, dựng mẫu bằng code hoặc dùng công cụ thiết kế theo quy mô
  thay đổi. Dừng ở bản mẫu khi người dùng yêu cầu chỉ thiết kế hoặc muốn duyệt trước.
- Với mọi role, đối chiếu luồng và trạng thái thực tế trong code. Giữ hành vi
  nghiệp vụ, validation, phân quyền, hợp đồng dữ liệu và các điểm vào hiện có
  trừ khi người dùng yêu cầu đổi. Kiểm tra accessibility, trạng thái tương tác,
  bố cục thích ứng và render trên thiết bị đích khi môi trường cho phép.

## Token UI cho Customer và Driver

- Ưu tiên `AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadius` trong
  `packages/giaohang_design/lib/src/app_theme.dart` khi tạo UI mobile mới.
- `NavColors` và `OrderColors` hỗ trợ UI hiện có. Giữ chúng trong Phase 1.

## Bảo vệ chức năng tìm và phân công tài xế

- Chỉ sửa hành vi tìm/phân công tài xế khi yêu cầu đang làm có liên quan trực tiếp.
  Khi sửa chức năng khác, tránh sửa các hàm điều phối, cách xếp hạng, số ứng viên
  hoặc nhịp gọi OSRM như một phần cleanup.
- Mốc triển khai và các giới hạn đã duyệt nằm trong
  `docs/handoff/fast_road_dispatch.md`. Mặc định xét 20 tài xế đủ điều kiện gần
  điểm lấy nhất theo đường chim bay, rồi chọn theo đường bộ trong nhóm này.
  Admin đổi `dispatch_candidate_limit` qua cấu hình có audit và snapshot đơn.
- Sau thay đổi liên quan, chạy `node tool/check_fast_dispatch.mjs` để bảo vệ
  kết quả chọn, chống lời mời trùng và số lần gọi mạng. Nếu sửa SQL ứng viên hoặc
  cấu hình, chạy thêm `supabase/tests/dispatch_candidate_limit.sql` và các SQL
  regression được liệt kê trong tài liệu bàn giao. Các script SQL rollback dữ liệu thử.
- Kiểm thử tốc độ mô phỏng bảo vệ ngân sách gọi mạng. Chỉ công bố độ trễ trên
  thiết bị sau khi có phép đo end-to-end. Khi thay đổi tiêu chí đã duyệt, cập nhật
  cả kiểm thử và tài liệu kèm lý do thay đổi.
