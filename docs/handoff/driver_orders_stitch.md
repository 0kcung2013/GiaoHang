# Đơn hàng tài xế — giao diện Stitch

## Phạm vi và nguồn

Trang Đơn hàng trong Driver app tiếp nối phong cách Tài khoản và Ví/Thu nhập.
Stitch thiết kế trước ba trạng thái Đơn mới / Đang chạy / Hoàn tất, sau đó
triển khai bằng Flutter. Nguồn thiết kế nằm tại
`docs/design/previews/stitch_driver_orders/`: PNG, HTML, brief và `source.json`.
Các số liệu trong mẫu/ảnh test là minh họa, không đưa vào runtime.

Không có dependency, biến môi trường, secret hay migration mới. Không cần
Stitch khi chạy app. Chạy Driver app theo setup hiện có, mở menu → Đơn hàng.

## Tổ chức và hợp đồng

- `DriverOrdersScreen` giữ cổng auth và bố cục, giới hạn nội dung 512dp.
- `DriverOrdersBody` tiếp tục dùng `driverByUserIdProvider`,
  `availableOrdersProvider`, `driverOrdersProvider` và `DriverWorkloadPolicy`.
  Không đổi điều kiện hiện tab Đơn mới, lọc trạng thái, số đếm hay refresh lỗi.
- `DriverOrdersFilterBar` giữ nhãn và semantics chọn; vùng chạm tối thiểu 48dp.
  Danh sách tiếp tục dùng lazy SliverList và PageStorageKey theo bộ lọc.
- `DriverOrderCard.showOrdersSummary` chọn biến thể riêng cho trang Đơn hàng.
  Thẻ ở Tổng quan và các nơi khác giữ mặc định cũ. State nhận/chuyển đơn,
  kiểm tra giờ server, số dư/khóa và điều hướng không chuyển vào widget trình bày.
- `DriverOrdersRoute` giữ hai địa chỉ có nhãn, cho phép xuống dòng.
  Khoảng cách dùng widget/provider hiện có một lần mỗi thẻ, không đổi OSRM.
- `DriverOrdersSummaryCard` chỉ trình bày dữ liệu và callback. Tiền thu người
  nhận, ứng ví và thực nhận tách riêng; số tiền của cả hai bước lấy/giao đều
  có thể đọc trực tiếp. Đơn cọc hàng đã trả tiền và đơn hoàn tiếp tục dùng
  `DriverOrderFinancePanel` để bảo toàn đối soát sổ ví/trạng thái cọc.
- Cảnh báo giám sát và nút hủy vẫn do widget cũ quyết định. Ví dụ đơn đã giữ
  hàng không xuất hiện nút hủy dù hình Stitch có nút này. Không tạo GPS giả,
  niêm phong hay điểm tín nhiệm từ nội dung bản mẫu.
- Thẻ hoàn tất mở sheet chi tiết và đánh giá khách hiện có. `netDriverIncome`
  và mốc hoàn tất vẫn dùng formatter/model cũ. Giới hạn bốn ngày chỉ là lọc
  hiển thị, không phải chính sách xóa hay lưu trữ dữ liệu.
- Header giữ menu, Hỗ trợ, thông báo và GPS debug. Không thêm route hoặc thanh
  điều hướng dưới. Chữ trên CTA cam dùng navy để đủ tương phản.

## Kiểm tra tập trung

Từ `packages/giaohang_mobile`:

```powershell
flutter analyze --no-pub lib/features/driver/screens/orders lib/features/driver/screens/home/widgets/driver_order_card.dart lib/features/driver/screens/home/widgets/driver_available_order_card.dart lib/features/driver/screens/home/widgets/driver_order_card_components.dart lib/features/driver/screens/driver_shell_screen.dart test/driver_orders_stitch_ui_test.dart
flutter test --no-pub test/driver_orders_ui_test.dart test/driver_orders_stitch_ui_test.dart test/driver_cancel_order_placement_test.dart test/driver_shell_screen_test.dart test/driver_white_orange_cards_test.dart test/driver_offer_acceptance_flow_test.dart test/driver_order_presentation_test.dart test/driver_order_finance_panel_test.dart test/driver_paid_goods_deposit_test.dart
```

Test mới kiểm tra 390×844, 320×568 với chữ 160%, landscape 844×390 với chữ 160%
và 1024×768; có giảm chuyển động. Bảo vệ các khoản tiền tách riêng, tab Đơn mới
ẩn khi đang giao, lọc bốn ngày, chuyển tab và khả năng cuộn tới nút thao tác.
Test cũ bảo vệ sheet chi tiết, nhận đơn theo giờ server và điều kiện hủy mới
đọc từ server. Các ảnh `flutter_*.png` được chụp từ widget thật với provider
giả lập; header trong ảnh test không thay thế kiểm tra shell thực.

Ảnh test xuất vào `.tmp/driver_orders_stitch/`, sau đó sao chép vào thư mục
preview. Font capture dùng `prepareUtrafficCaptureFonts`; cách chuẩn bị font
xem `docs/handoff/driver_account_stitch.md`. Chưa build phát hành hoặc kiểm thử
trên thiết bị/tài khoản thật; chưa thực hiện nhận, hủy hay giao đơn thật.

## Vận hành và khôi phục

Analyze tập trung và các nhóm test liệt kê trên đã qua. Ảnh Flutter đã kiểm tra
bằng mắt tại viewport 390×844; kiểm tra layout/thao tác bằng widget test trên
cả bốn kích thước. Không chạy full test suite hoặc build phát hành.

Kiểm tra tài khoản đang online/không có đơn, đang giao và offline. Nếu lỗi
tải dữ liệu, nút thử lại vẫn invalidate provider hiện có. Nếu khoảng cách
không có kết quả, giữ trạng thái chưa xác định và nút tải lại, không thay bằng
khoảng cách hay ETA giả. Không sửa phân công, GPS, sổ ví hoặc dữ liệu để chữa
lỗi trình bày.

Khôi phục bằng cách revert phần trình bày Orders, cờ tùy chọn trên các thẻ
dùng chung và nhánh header Orders; giữ các thay đổi Tài khoản/Ví đã được duyệt.
Không có dữ liệu hoặc migration cần rollback.
