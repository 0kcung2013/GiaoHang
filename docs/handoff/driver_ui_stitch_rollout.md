# Đồng bộ giao diện tài xế theo Stitch

## Phạm vi

Người dùng yêu cầu sửa toàn bộ UI tài xế theo phong cách của Tài khoản,
Ví/Thu nhập và Đơn hàng đã duyệt, chỉ thay đổi phần nhìn.

| Nhóm | UI được đồng bộ |
|---|---|
| Tổng quan và menu | Header, drawer, trạng thái online/offline, thẻ công việc, rỗng/tải/lỗi, khóa nhận đơn, PIN, thông báo số dư |
| Tìm đơn | FreePick, bán kính, thẻ/carousel đơn, Gần tôi/Vùng hoạt động/Về điểm đến, chọn vùng, bản đồ chọn điểm đến |
| Lời mời | Nhận đơn toàn màn hình, tiền/tuyến/đếm ngược, chuyển đơn, xác nhận và giới hạn lượt |
| Thực hiện đơn | Chi tiết hàng/tuyến/tài chính, dẫn đường và các panel nổi, quy trình lấy/giao/hoàn, ETA, liên hệ và tin nhắn |
| Bằng chứng và ngoại lệ | Mã lấy hàng, chụp/xem/xóa ảnh, xác nhận giao, chờ người nhận, giữ hàng, giao lại, báo sự cố |
| Kiểm soát và hỗ trợ | Hủy đơn, giám sát/GPS/debug, vi phạm, chi tiết quyết định và khiếu nại, hỗ trợ và hội thoại |
| Tài khoản và tài chính | Form chỉnh sửa hồ sơ và trạng thái yêu cầu, nạp ví, xác nhận ứng ví, đăng xuất; giữ ba trang đã duyệt |
| Trước đăng nhập | Email/mật khẩu, đăng ký KYC theo bước hiện có, tài liệu/ảnh, chờ duyệt/từ chối, khôi phục mật khẩu và màn sai vai trò |
| Màn dùng chung | Thông báo, chat, hỗ trợ, đánh giá, sự cố, hoàn hàng, ETA và các thẻ thông tin khi mở từ app Driver |

Các file PNG/HTML của năm mẫu bổ sung do Stitch tạo nằm tại
`docs/design/previews/stitch_driver_full/`. `brief.txt` và `source.json` ghi nguồn.
`implemented_surfaces.json` liệt kê file trình bày được thay đổi so với mốc đầu
đợt đồng bộ. Không có nội dung mẫu được đưa vào dữ liệu runtime.

## Cấu trúc style

- `driver_stitch_style.dart`: palette/typography của ba màn đã duyệt.
- `driver_ui_tokens.dart`: vai trò màu và radius của UI Driver, tham chiếu
  palette Stitch và token chung; marker/tuyến bản đồ giữ token trước đó.
- `driver_stitch_theme.dart`: theme của MaterialApp Driver, gồm nút, input,
  card, dialog, sheet, app bar và font. Chỉ chọn nhánh Driver trong `main.dart`.
- `core/theme/mobile_ui_style.dart`: ThemeExtension để UI dùng chung nhận
  palette và radius theo app đang mở. Khi không có extension, fallback chính
  xác về AppColors/AppRadius hiện có. Không dùng extension để suy ra quyền.
- Tổng quan giữ chiều rộng đọc 512dp khi màn rộng. Lời mời dùng thẻ trắng
  có khoảng đệm. Các màn bản đồ giữ vùng bản đồ và lớp điều khiển hiện có.
- Đăng nhập và đăng ký tài xế dùng nền trắng, form tối đa 500dp, thanh tiến độ
  5 bước hoặc 4 bước nếu đã điền sẵn tài khoản. Bước phương tiện hiển thị
  trực tiếp ba lựa chọn cũ, mặc định xe máy. Chữ lớn chuyển các lựa chọn
  sang chiều dọc. [Xem trước hai màn hình](../design/previews/driver_auth.png).
- Logo trong form là `assets/images/driver_auth_mark.png` thuộc
  `packages/giaohang_mobile`. [Công cụ xuất icon](../../tool/app_icons/README.md)
  tạo lại logo từ `driver.svg`. Nếu thiếu ảnh, kiểm tra khai báo trong
  `pubspec.yaml` của package, chạy `flutter pub get` ở gốc và khởi động lại app.
  Thay đổi đi cùng bản phát hành Driver, không cần triển khai backend.

Không đổi token toàn cục của `giaohang_design`. Không thêm dependency, biến
môi trường, secret, dịch vụ, RPC, bảng hay migration. Không cần Stitch lúc chạy.

## Hợp đồng giữ nguyên

Các thao tác đọc/ghi vẫn dùng provider, repository và service cũ. Không thay
auth, validation, điều hướng, thứ tự KYC, thuật toán/tiêu chí tìm hoặc phân công,
thời gian nhận đơn, OSRM, GPS, realtime, upload ảnh, mã bàn giao, giữ/chờ/hoàn
hàng, quy tắc khóa/vi phạm hay tính tiền. Các confirm sheet vẫn giữ điều kiện
enabled/loading, bắt buộc ảnh/PIN/mã, retry và khả năng quay lại như trước.

Mẫu Stitch được chuẩn hóa để bỏ KPI, hạng tài xế, bảo hiểm, thưởng, hotline,
ETA/GPS và người nhận/địa điểm tự suy diễn. App đăng nhập bằng Email. Chế độ
nhận đơn giữ đúng ba chế độ và lựa chọn dưới 5 km/dưới 10 km/không giới hạn
đang có; không lấy lựa chọn khoảng cách từ mẫu. Các bước KYC giữ thứ tự trong
wizard thực tế, không dùng thứ tự giấy tờ do Stitch gợi ý. Form xác nhận giao
không thêm ô ghi chú. Không thêm nút/thao tác mới từ hình tham khảo.

Đối chiếu AST các lời gọi provider/service/điều hướng với mốc đầu đợt sửa không
phát hiện khác biệt. Đây là kiểm tra phạm vi bổ sung, không thay kiểm thử hành vi.

## Kiểm tra

Đã format các file UI và analyze tập trung phần Driver, theme, UI dùng chung
vừa sửa và test mới. Không chạy toàn bộ test suite hoặc build phát hành.

Lượt xác nhận cuối: **236 test đạt trong 35 file kiểm thử tập trung**, analyze
sạch và `git diff --check` sạch. `verification.json` trong thư mục preview ghi
danh sách test và các viewport; không phải kiểm thử end-to-end trên thiết bị.

Nhóm widget test gồm auth/KYC, chế độ nhận đơn, dashboard, shell/drawer, lời
mời, chi tiết/quy trình giao, bằng chứng, PIN, ứng/nạp ví, hồ sơ, giám sát,
hủy, vi phạm, chờ/giữ hàng, sự cố, FreePick, thông báo, chat, hỗ trợ, khôi phục
mật khẩu và ba màn Stitch đã làm trước đó. Danh sách lệnh tái kiểm tra:

```powershell
# Từ packages/giaohang_mobile, chọn nhóm UI vừa sửa khi kiểm tra tiếp.
flutter test --no-pub test/driver_full_stitch_ui_test.dart test/driver_auth_ui_test.dart test/driver_incoming_offer_layout_test.dart
flutter test --no-pub test/driver_dispatch_preferences_test.dart test/driver_dashboard_offer_visibility_test.dart test/driver_shell_screen_test.dart test/driver_drawer_availability_test.dart
flutter test --no-pub test/driver_delivery_confirmation_sheet_test.dart test/driver_navigation_four_steps_test.dart test/driver_order_presentation_test.dart test/driver_cancel_order_placement_test.dart
flutter test --no-pub test/help_center_test.dart test/notification_inbox_ui_test.dart test/order_contact_chat_sheet_test.dart test/password_recovery_ui_test.dart
```

Test mới kiểm tra 390×844, 320×568 và landscape 844×390 với chữ 160%,
1024×768, giảm chuyển động, thao tác tiếp tục giao và cách ly palette Customer.
Sáu ảnh `flutter_*.png` chụp widget thật với dữ liệu giả lập: Tổng quan, đăng
nhập, chế độ nhận đơn, chi tiết, xác nhận giao và hỗ trợ. Ảnh widget không
thay thế kiểm tra camera/bản đồ/thanh toán và GPS trên thiết bị thật.

Một kỳ vọng cũ của test FreePick được cập nhật về nội dung bán kính vốn đã
hiển thị trước đợt sửa. Không đổi label runtime, bán kính hoặc cách tìm đơn.
Test tách app cũng dùng đúng tooltip quay lại riêng của Driver vốn đã có,
thay cho tooltip của bộ auth dùng chung. Không đổi route hay nhãn runtime.

## Setup, giới hạn và khôi phục

Chạy Driver app theo README hiện có. Kiểm tra từ đăng nhập qua menu, một đơn
đang làm và các sheet phụ. App Customer tiếp tục dùng theme hiện có; khi thêm
UI dùng chung mới, dùng `MobileUiStyle.of(context)` thay vì gắn palette Driver.

Ảnh capture xuất vào `.tmp/driver_full_stitch/` rồi sao chép vào thư mục preview.
Font capture dùng `prepareUtrafficCaptureFonts`, setup tại tài liệu Tài khoản
Stitch. Chưa build APK/IPA/web phát hành, kiểm tra thiết bị thật hoặc giao dịch
và đơn hàng thật. Không mô tả toàn bộ trạng thái runtime như đã được kiểm tra
trên thiết bị chỉ từ ảnh widget.

Nếu cần khôi phục, revert các file trình bày trong danh mục và nhánh theme Driver
ở `main.dart`, giữ các thay đổi Tài khoản/Ví/Đơn hàng đã được duyệt trước đó.
Không rollback database hoặc thay dữ liệu để xử lý lỗi hiển thị.

## Cập nhật 2026-11-30 về chi tiết đơn hàng và thứ tự tin nhắn CSKH

- **Màn Chi tiết đơn hàng tài xế (`DriverOrderDetailsLayout`, `DriverOrderDetailsContent`, `driver_order_detail_sections.dart`):**
  - Chi tiết đơn có thanh tiêu đề và nút mở bản đồ, thẻ mã đơn và trạng thái, lộ trình, kiện hàng, ghi chú khách và bảng kê tài chính. Hai ô **Gọi điện** và **Hỗ trợ** nằm cùng hàng. Mở **Gọi điện** để gọi hoặc nhắn người gửi. Mở **Hỗ trợ** để trao đổi với CSKH hoặc báo sự cố.
  - Giữ nguyên hợp đồng giữ `FlutterMap` và `DriverSwipeAction` bằng `Offstage`, luồng đặt cọc hàng hóa (`DriverGoodsDepositPanel` / `DriverGoodsDepositRegion`) và hành động hủy đơn (`DriverCancelOrderAction`).
- **Thứ tự tin nhắn CSKH trên Operations Web (`RiskCaseConversation`, `risk_report_repository.dart`):**
  - Cố định thứ tự thời gian tăng dần (`ascending: true` + sắp xếp theo `createdAt` + tự cuộn xuống cuối) để tin nhắn mới nhất luôn nằm dưới cùng sát ô nhập phản hồi.

## Icon chat nổi CSKH trên Customer và Driver

- Mặc định ẩn. Khi đăng nhập, app tải thông báo CSKH chưa đọc. Trong phiên làm
  việc, Realtime cập nhật số tin và nút mở hồ sơ của tin chưa đọc mới nhất.
- Nút ẩn khi đang mở hội thoại hỗ trợ chung, theo đơn hoặc báo cáo sự cố,
  kể cả khi có tin mới đến. Khi đóng chat, nút hiện lại nếu còn tin chưa đọc.
  Với hội thoại mở từ nút nổi, app đánh dấu các thông báo được chọn của hồ sơ
  đó là đã đọc sau khi đóng thành công. Tin đến trong lúc chat đang mở và tin
  của hồ sơ khác vẫn chờ xử lý. Nếu mở hồ sơ hoặc cập nhật đã đọc thất bại,
  người dùng có thể thử lại từ nút nổi hoặc mục **Thông báo**.
- Tin chưa đọc có thể liên quan đến đơn đã kết thúc. Hội thoại vẫn truy cập
  được từ **Thông báo** sau khi đã đọc. Người dùng có thể kéo nút để đổi vị trí
  hoặc thả vào vùng **Ẩn icon chat**. Tin đến tiếp theo sẽ hiện lại nút.
  Khi mở phiên mới, app hiển thị các tin còn chưa đọc từ máy chủ.
- Triển khai thay đổi bằng bản phát hành của từng app. Luồng dùng bảng
  `notifications`, Realtime và hai loại tin `support_ticket_message`,
  `risk_report_message`. Nếu chuông có phản hồi mà nút không hiện, kiểm tra
  `is_read` và `support_ticket_id` hoặc `risk_report_id` của thông báo.
- Chạy `flutter test test/in_app_notification_host_test.dart test/general_support_chat_test.dart`
  trong `packages/giaohang_mobile`. Với bản phát hành, mở hỗ trợ từ app rồi gửi
  một phản hồi từ CSKH để kiểm tra nút vẫn ẩn khi chat đang mở. Đóng chat và mở
  lại từ nút nổi để kiểm tra trạng thái đã đọc trong hộp thư.
