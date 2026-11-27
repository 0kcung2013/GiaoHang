# Ví và Thu nhập tài xế — giao diện Stitch

## Phạm vi

Hai tab Ví / Thu nhập trong Driver app theo bản mẫu ở
`docs/design/previews/stitch_driver_finance/`. File HTML/PNG là output của Stitch;
các file brief và `nguon_thiet_ke.json` ghi nguồn thiết kế, không chứa dữ liệu thật.

Giao diện Flutter tiếp tục đọc `driverWalletSummaryProvider`,
`driverWalletTransactionsProvider` và realtime/lifecycle refresh đã có. Không đổi
service VNPAY, sổ ví, công thức thu nhập, RPC, migrations hoặc quyền truy cập.
Không có dependency, biến môi trường hay secret mới. Không cần Stitch khi chạy app.

## Tổ chức và hành vi

- `DriverWalletContent` giữ tab đang chọn và composition của hai nội dung.
- `WalletBalanceHero` hiển thị số dư khả dụng, tiền đang giữ, cảnh báo số dư âm
  và hai thao tác. `Nạp tiền` gọi callback cũ để mở sheet nhập số tiền/VNPAY.
  `Rút tiền` chỉ dùng được khi có handler; runtime hiện tại không truyền handler.
- `WalletTransactionList` giữ nhóm theo ngày Việt Nam và quy tắc số tiền có dấu
  của model. Đơn ứng COD chỉ xuất hiện theo quy tắc lọc lịch sử cũ; không trừ lặp.
- `DriverIncomeContent` giữ bộ lọc kỳ và chỉ tính các khoản `isIncome` hoàn tất;
  nạp ví, phí sàn, tiền ứng/hoàn ứng không trở thành thu nhập. Tổng này không được
  gọi là “thực nhận sau phí”. Thu nhập giao/hoàn hàng vẫn theo model cũ.
- `DriverIncomeChart` chỉ vẽ dữ liệu bucket hiện có. Vùng cột cao 120dp với chung
  baseline; chiều cao bằng `120 × amount / max`. Nhãn/tooltip không làm co cột.
  Tooltip/semantics giữ số tiền đầy đủ; nhãn cột rút gọn theo nghìn đồng.
- `DriverStitchStyle` và `DriverStitchCard` giữ style được dùng chung cho Driver.
  `DriverAccountStyle` giữ API tương thích và tham chiếu vào style chung.
- Header Ví & Thu nhập dùng cách trình bày như Tài khoản, giữ menu, hỗ trợ,
  thông báo và GPS debug. Không thêm thanh điều hướng dưới hoặc route mới.

## Khác biệt có chủ đích với bản HTML

Nội dung thật, số lượng giao dịch và tiền được lấy từ provider, không lấy từ
số minh họa trong bản mẫu. Giữ quy tắc tải tối đa 100 giao dịch của service cũ;
giao diện này không bổ sung tải lịch sử toàn bộ hoặc phân trang mới.

Chữ nút cam dùng navy để đủ tương phản. Chữ lớn có thể xếp dọc các thao tác,
hàng giao dịch và cuộn riêng biểu đồ theo chiều ngang. Không bịa thời gian
đồng bộ mới trên thẻ ví; mốc kỳ/cập nhật thu nhập giữ nguồn thời gian hiện có.

## Kiểm tra tập trung

Từ `packages/giaohang_mobile`:

```powershell
flutter analyze --no-pub lib/features/driver/screens/earnings lib/features/driver/screens/widgets/driver_stitch_style.dart lib/features/driver/screens/widgets/driver_stitch_card.dart lib/features/driver/screens/account lib/features/driver/screens/driver_shell_screen.dart test/driver_finance_stitch_ui_test.dart test/driver_earnings_screen_test.dart test/driver_white_orange_cards_test.dart
flutter test --no-pub test/driver_earnings_screen_test.dart test/driver_finance_stitch_ui_test.dart test/driver_white_orange_cards_test.dart test/driver_shell_screen_test.dart test/driver_income_breakdown_test.dart test/driver_wallet_period_test.dart test/driver_account_stitch_layout_test.dart
```

Test kiểm tra 390×844, 320×568 với chữ 160%, landscape 844×390 với chữ 160%
và 1024×768; bảo vệ tỷ lệ 180/160, giá trị zero, chuyển kỳ, loại trừ nạp ví
khỏi thu nhập, nạp tiền và rút tiền disabled. Các test cũ tiếp tục bảo vệ khoản
nạp chờ, ứng COD và thu nhập giao/hoàn hàng.

Ảnh widget test với dữ liệu mẫu được xuất vào `.tmp/driver_finance_stitch/`.
Font chụp dùng `prepareUtrafficCaptureFonts`; cách chuẩn bị font xem
`docs/handoff/driver_account_stitch.md`. Ảnh fallback không đủ để kết luận về font.

## Vận hành và khôi phục

Chạy Driver app theo setup hiện có, mở menu → Ví & Thu nhập. Kiểm tra tiền khả
dụng/giữ với tài khoản thật, pending/failed top-up và cập nhật sau khi quay lại
từ VNPAY. Thay đổi này chỉ kiểm tra UI, không thực hiện giao dịch tiền thật.

Nếu cần khôi phục, revert các widget earnings, nhánh header tài chính và style
được tách dùng chung. Không có migration hay dữ liệu cần rollback. Không dùng
số tiền minh họa hoặc tự điều chỉnh sổ ví để xử lý lỗi hiển thị.

## Kết quả xác nhận

Analyze tập trung đã sạch. Các test màn Ví/Thu nhập, sổ ví theo kỳ, bucket thu
nhập, Driver shell, tài khoản và bốn viewport đã qua. Hai ảnh render Flutter
(dữ liệu minh họa, phần body không có app bar) được lưu ở
`docs/design/previews/stitch_driver_finance/flutter_vi_driver.png` và
`flutter_thu_nhap_driver.png`. Test xuất ảnh vào `.tmp/driver_finance_stitch/`;
font capture dùng helper và setup tại tài liệu Tài khoản Stitch.
Chưa build phát hành, kiểm thử thanh toán thật hoặc chạy trên thiết bị thật.
