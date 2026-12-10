# Digital Twin cho Admin (`/admin-home`)

Màn **Tổng quan quản trị** (`AdminDashboardScreen`) hiển thị giao diện Command Center Dark HUD kết hợp sân khấu **4D Digital Twin** (6 phân hệ vận hành), bản đồ phân bố địa lý, cảnh báo thời gian thực, dòng sự kiện và biểu đồ phân tích đa chiều.

## Nguồn dữ liệu & Phân quyền

- Đọc đồng thời từ 3 RPC chỉ-đọc hiện có trên Supabase:
  1. `public.support_dashboard_snapshot(p_range)` (`today` | `7d` | `30d` | `all`): mở quyền thêm cho vai trò `admin` thông qua migration [20261128034000_admin_digital_twin_snapshot_access.sql](../../supabase/migrations/20261128034000_admin_digital_twin_snapshot_access.sql) (không thay đổi payload, không lộ PII, vẫn từ chối khách hàng/tài xế/ẩn danh bằng `42501`).
  2. `public.case_management_dashboard()`: số liệu tổng hợp hồ sơ CSKH và sự cố (Admin-only).
  3. `public.admin_dashboard_stats()` + đếm trạng thái qua `SupabaseAdminRepository`: hàng đợi cần duyệt của Admin (KYC, thay đổi hồ sơ, tài khoản bị khóa) và doanh thu đơn đã giao.
- Khi 1 nguồn phụ bị lỗi, các phần phụ tương ứng hiển thị `—`, tuyệt đối không hiển thị số `0` giả.
- Cập nhật dữ liệu theo tín hiệu Supabase Realtime từ `orders`, `support_tickets`, `risk_reports`, `drivers` và `driver_profile_change_requests`. Gom tín hiệu trong 2,5 giây và tải bản chụp dưới nền, mỗi lần chỉ chạy một đợt đọc nền. Thay đổi hồ sơ CSKH và sự cố chỉ tải lại số liệu vận hành. Số liệu quản trị toàn hệ thống được gom riêng, với khoảng cách tối thiểu 20 giây giữa hai lần đọc nền.
- Đèn **Trực tiếp** phản ánh trạng thái đăng ký kênh. Khi kênh gián đoạn, trang giữ bản chụp gần nhất, hiện **Chờ đồng bộ** và cho thử lại. Đối soát chạy sau 45 giây khi gián đoạn hoặc sau 2 phút yên lặng khi đang kết nối để làm mới số liệu theo thời gian, ví dụ SLA và vị trí tài xế đã cũ. Lần tải nền tạm dừng khi Admin chuyển tab. [Supabase Realtime Postgres Changes](https://supabase.com/docs/guides/realtime/postgres-changes)

## Các thành phần chính

- **Hàng đợi phê duyệt & tài khoản** (`AdminDecisionQueue`): giữ trên cùng với quyền truy cập nhanh KYC, Thay đổi hồ sơ và Tài khoản vô hiệu hóa.
- **Sân khấu 4D 6 phân hệ** (`AdminTwinStage`): `Đơn hàng`, `Đội tài xế`, `Khách hàng`, `Dòng tiền`, `Hỗ trợ & sự cố`, `Chất lượng` kết nối về lõi điều hành trung tâm; bấm vào mô hình hoặc thẻ để chuyển tới màn quản trị tương ứng.
- **Bản đồ phân bố vận hành** (`Vietnam3DMapPanel`): bản đồ địa giới 34 tỉnh/thành trong `AdminCommandCockpit`, có bộ lọc đơn hàng, tài xế và hồ sơ CSKH.
- **Tổng quan tỉnh đa biểu đồ** (`AdminProvinceOverview`): bấm địa giới, điểm nóng hoặc bộ chọn tỉnh để mở chế độ `/admin-home?section=overview&view=province&q=<mã tỉnh>`. Camera phóng mượt ~420 ms (`easeOutCubic`) vào khung đất liền chính của tỉnh, làm mờ rồi **ẩn sạch 100% 33 tỉnh còn lại** để tách riêng khối địa giới 3D ở trung tâm, kèm ô định vị **Toàn quốc** góc trái dưới và khung đảo xa bờ kèm nút **Toàn địa giới** góc phải dưới khi tỉnh có hải đảo tách rời (ví dụ Côn Đảo của TP. Hồ Chí Minh). Toàn bộ không gian xung quanh mở thành buồng lái tổng quan gồm **dải 6 KPI cấp tỉnh** và **7 khối biểu đồ phân tích** (phễu 5 trạng thái đơn, sóng kép đơn & CSKH 24h, top 5 nhóm hàng hóa, cột & đường xu hướng 12 khung 2-giờ, vòng Donut cơ cấu 3 tab Trạng thái/Đội xe/CSKH, Radar chất lượng 5 trục & mật độ cụm nội tỉnh, đồng hồ vòng cung SLA/Đội xe & cảnh báo nóng). Bấm **Về tổng quan toàn quốc**, ô mini-map hoặc phím `Esc` để trở về chế độ tổng hợp. Bản chụp hiện giới hạn 500 đơn có tọa độ gần nhất cho lớp điểm bản đồ, nên số liệu tỉnh phản ánh phạm vi bản chụp này.
- **Cảnh báo & Dòng sự kiện** (`AdminTwinAlertsPanel`, `AdminTwinRealtimeFeedPanel`): cảnh báo xếp theo độ nghiêm trọng và luồng sự kiện mới nhất.
- **Biểu đồ phân tích** (`AdminTwinAnalyticsGrid`): biểu đồ theo giờ 24h, phân bổ trạng thái đơn, hình thức thanh toán, loại hàng phổ biến, nhóm sự cố, đội xe và chất lượng dịch vụ.

## Hiệu năng bản đồ

Chọn tỉnh, về toàn quốc và dùng nút phóng thu cập nhật camera trực tiếp. Bộ nhớ đệm tái sử dụng đường biên khi phép chiếu giữ nguyên và bỏ qua các tỉnh ngoài khung vẽ. Viền rê chuột và tooltip cập nhật khi con trỏ chuyển sang tỉnh khác. Lớp hiển thị viền được vẽ riêng khỏi nền bản đồ.

Khi bản chụp mới đi qua luồng realtime, các điểm và thống kê tỉnh giống bản chụp trước dùng lại kết quả đã tính. Các biểu đồ so sánh giá trị chuỗi số liệu để tránh vẽ lại khi chỉ thay đổi giờ đồng bộ.

Trong Chrome headless ở bản debug với dữ liệu mẫu, ba lượt chọn TP. Hồ Chí Minh và quay lại toàn quốc sau khi làm nóng giao diện giảm từ 12 lần vẽ lớp bản đồ chính xuống 6. Trung vị của khoảng ngắt khung dài nhất trong mỗi thao tác giảm từ 359 ms xuống 233 ms.

## Kiểm tra & Triển khai

1. Áp dụng migration `20261128034000_admin_digital_twin_snapshot_access.sql` (sau `20261127063500_support_dashboard_snapshot.sql`).
2. Chạy kiểm thử SQL rollback-safe: `supabase/tests/admin_digital_twin_snapshot.sql`.
3. Chạy kiểm thử Flutter tập trung trong `apps/operations_web`:
   `flutter test --no-pub test/admin_workspace_test.dart test/admin_digital_twin_test.dart test/admin_repository_test.dart test/admin_waiting_decisions_test.dart`

## Khôi phục an toàn

- Frontend chỉ dùng thêm RPC đọc; muốn quay lại phiên bản cũ chỉ cần khôi phục code Flutter của `AdminDashboardScreen`, `AdminDecisionQueue` và `AdminMetrics`.
- Nếu cần thu hồi quyền gọi `support_dashboard_snapshot` của Admin, chạy lại `CREATE OR REPLACE FUNCTION private.support_dashboard_snapshot` từ `20261127063500_support_dashboard_snapshot.sql`.
