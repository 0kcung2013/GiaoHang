# Tài khoản tài xế theo mẫu Stitch

## Phạm vi và nguồn thiết kế

Áp dụng cho trang Tài khoản trong Driver app. Bản mẫu đã được người dùng chọn
ở `docs/design/previews/stitch_driver_account/tai_khoan_driver.html` và `.png`.
`yeu_cau_gui_stitch.txt` giữ brief gốc, `nguon_thiet_ke.json` giữ mã project/screen
Stitch. Không cần kết nối Stitch để chạy giao diện đã triển khai.

Giao diện dùng dữ liệu thật từ `currentDriverAccountProfileProvider`,
`currentDriverProfileChangeProvider` và `businessSettingsProvider` hiện có.
Không đổi RPC, schema, quyền truy cập, runtime config hay cơ chế lưu ảnh.

## Tổ chức code

- `driver_account_screen.dart` giữ provider, refresh và điều phối hành động.
- `widgets/driver_account_content.dart` ghép các vùng trình bày, dùng cả trong
  app và kiểm tra ảnh; không chứa tài khoản mẫu.
- Profile, thông tin, phương tiện, giấy tờ, phí sàn và menu có widget riêng.
- `utils/driver_account_style.dart` giữ API style của Tài khoản và tham chiếu
  `features/driver/screens/widgets/driver_stitch_style.dart`. Biến thể này dùng
  chung cho Tài khoản và Ví/Thu nhập Driver; font vẫn từ package design chung.
- Driver shell chỉ thay phần title, nền và kiểu nút menu khi mở Tài khoản.
  Giữ drawer và các tab/route hiện tại.

## Hành vi và khác biệt có chủ đích với mẫu

Thông tin cá nhân/phương tiện/giấy tờ vẫn chỉ đọc. Nút chỉnh sửa thay nhãn theo
yêu cầu đang nháp/chờ duyệt/áp dụng và giữ sheet xét duyệt cũ. Phản hồi Admin
và trạng thái yêu cầu vẫn được hiển thị. Đăng xuất vẫn có sheet xác nhận,
chống thao tác lặp và báo lỗi khi thất bại.

Giấy tờ mở sẵn để giống mẫu, nhưng vẫn thu gọn được; số căn cước/bằng lái che
toàn bộ trừ bốn ký tự cuối. Mã hồ sơ hiển thị tám ký tự và có thể sao chép.
Phí sàn đọc tỷ lệ đang cấu hình, không cố định 0%. Nếu tải lỗi sẽ hiện thử lại.

Không đưa các dữ liệu Stitch tự suy diễn như “Hoàn thành tốt” hay “Hạng A1”
vào tài khoản thật. Không bổ sung thanh tab giả hoặc một trang Cài đặt mới;
menu, hỗ trợ, thông báo và điểm vi phạm mở các luồng sẵn có.
Chữ CTA cam dùng navy để giữ tương phản; chiều cao vùng bấm và xuống dòng
theo text scale được ưu tiên khi khác bản HTML cố định.

## Setup và kiểm tra tập trung

Không có dependency, migration, biến môi trường hoặc secret mới. Dùng setup
Flutter workspace hiện tại. Chạy từ `packages/giaohang_mobile`:

```powershell
flutter analyze --no-pub lib/features/driver/screens/account lib/features/driver/screens/driver_shell_screen.dart test/driver_account_ui_test.dart test/driver_account_stitch_layout_test.dart
flutter test --no-pub test/driver_account_ui_test.dart test/driver_account_stitch_layout_test.dart test/driver_profile_change_request_sheet_test.dart test/driver_shell_screen_test.dart
```

Kiểm tra bố cục ở 390×844, 320×568 với chữ 160%, landscape 844×390 với chữ
160% và khung rộng 1024×768. Các test bảo vệ giấy tờ che số, các lối điều hướng,
yêu cầu đang chờ, đăng xuất và thử lại khi phí sàn lỗi.

Test bố cục xuất ảnh phần nội dung Flutter (dữ liệu mẫu) vào
`.tmp/driver_account_stitch/flutter_account_390.png`. Font chụp dùng helper
`prepareUtrafficCaptureFonts`; để chụp đúng Plus Jakarta Sans, tải font mã nguồn
mở vào `.tmp` từ gốc repository trước khi chạy test:

```powershell
New-Item -ItemType Directory -Path .tmp -Force | Out-Null
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/google/fonts/main/ofl/plusjakartasans/PlusJakartaSans%5Bwght%5D.ttf' -OutFile '.tmp/PlusJakartaSans-Regular.ttf'
```

Helper cho phép font fallback để test vẫn chạy offline; ảnh fallback không
được dùng để kết luận khớp typography. File font chỉ phục vụ capture, không
thêm vào Git hoặc thay chính sách font runtime của app.

Ảnh Flutter đã đối chiếu với mẫu nằm tại
`docs/design/previews/stitch_driver_account/flutter_tai_khoan_driver.png`.
Ảnh này chụp phần nội dung bằng widget test với dữ liệu minh họa và font Plus
Jakarta Sans; không bao gồm app bar, không phải ảnh phiên đăng nhập thiết bị thật.
Analyze tập trung và bốn file test trên đã qua; chưa build phát hành hay chạy
kiểm tra end-to-end trên thiết bị thật trong thay đổi giao diện này.

## Vận hành và khôi phục

Chạy app từ `apps/driver_app`, mở drawer → Tài khoản. Kiểm tra bằng tài khoản
tài xế đã xác minh, tài khoản thiếu giấy tờ và tài khoản có yêu cầu chỉnh sửa.
Kéo xuống để refresh hồ sơ; nút Thử lại khôi phục riêng dữ liệu tải lỗi.
Nếu tỷ lệ phí sàn chưa tải được, kiểm tra cấu hình/dịch vụ hiện có thay vì
hiển thị tỷ lệ mẫu. Các ảnh test là dữ liệu minh họa, không thay cho kiểm tra
đăng nhập, tải avatar/R2 và realtime trên thiết bị thật.

Muốn khôi phục phần nhìn cũ, revert các thay đổi UI account và nhánh header
Tài khoản trong driver shell; không có migration hay dữ liệu cần rollback.
