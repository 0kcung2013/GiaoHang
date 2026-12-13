# Customer · Theo dõi theo Stitch

Mẫu tra cứu, tìm tài xế, đang giao và bản đồ toàn màn hình nằm trong
[bộ mẫu Customer](../design/previews/stitch_customer/index.html).
Các mã màn hình tham chiếu nằm trong [source.json](../design/previews/stitch_customer/source.json).

## Triển khai

- Màn Theo dõi trong `features/customer/screens/tracking` dùng nền, thẻ và
  nút của Soft Minimalism. Form thu gọn sau tra cứu khi đủ chỗ. Màn hẹp hoặc
  chữ lớn giữ nút tra cứu ở hàng riêng.
- Đơn chưa hiển thị bản đồ có tóm tắt điểm lấy và điểm giao. Đơn có bản đồ
  hiện trạng thái và ETA trước bản đồ. Trạng thái chờ, tải lỗi, mã không tìm
  thấy, thử lại và hủy đơn giữ các hành động hiện có.
- Bản đồ toàn màn hình dùng dữ liệu FlutterMap cùng điểm, tuyến, tiến độ
  và chú giải giao thông hiện có. Địa chỉ trong phần tổng quan và thanh
  bản đồ lấy từ đơn. Dữ liệu trên ảnh Stitch chỉ để minh họa.
- Điều kiện hiển thị tài xế, ETA, bằng chứng, đánh giá và hỗ trợ theo đơn
  giữ theo nghiệp vụ hiện có. Thẻ tài xế dùng bố cục gọn trong Theo dõi.
- **Hành trình đơn hàng** hiện các mốc từ lúc đặt đơn đến trạng thái hiện tại.
  Đường nối dừng ở mốc cuối. Mốc đang xử lý có nhãn **Hiện tại**. Đơn giao
  thành công chỉ hiện mốc hoàn hàng nếu có trong nhật ký. Với đơn hủy hoặc
  gián đoạn, các mốc trước đó lấy từ trạng thái đơn và nhật ký hiện có.
  Xem [mẫu Stitch · Hành trình đang giao](https://stitch.withgoogle.com/projects/14239747847941622484?screen=13105dcfea8c4f28911f0c89954756ef).
- Cập nhật Realtime chạy nền khi đơn đã hiển thị. Hành trình dùng dữ liệu đang có trong lúc đọc nhật ký mới. Nút làm mới chỉ hiện vòng xoay khi khách bấm. Các bản cập nhật liên tiếp chỉ khác dữ liệu giám sát GPS hoặc `updated_at` không kích hoạt tải lại đơn, nhật ký và ảnh bàn giao. Kênh vị trí tài xế tiếp tục cung cấp vị trí trên bản đồ.

## Cấu hình và kiểm tra

Dùng cấu hình Customer hiện có. Không có dependency, biến môi trường,
secret, migration hoặc bước triển khai dịch vụ mới.

Từ `packages/giaohang_mobile` chạy kiểm tra tập trung.
Nếu chưa đọc được nhật ký sau khi tải lỗi, kiểm tra hành trình theo trạng
thái đơn và bấm **Làm mới trạng thái đơn hàng** để tải lại nhật ký.

```powershell
flutter analyze --no-pub lib/features/customer/screens/tracking test/customer_tracking_ui_test.dart test/customer_tracking_stale_location_test.dart
flutter test --no-pub test/customer_tracking_ui_test.dart test/customer_tracking_stale_location_test.dart test/customer_tracking_completed_map_test.dart test/customer_tracking_position_test.dart test/tracking_traffic_route_test.dart test/tracking_location_motion_test.dart test/tracking_location_freshness_test.dart
```

Thêm `--dart-define=TRACKING_MOTION_CAPTURE=true` để ghi ảnh widget test vào
`.tmp/tracking-motion/`. Các ảnh dùng dữ liệu giả lập. Widget test có thể
hiện trạng thái tải lỗi do tile OSM qua mạng bị chặn. Có thể khôi phục UI cũ
bằng cách hoàn tác nguồn và test Theo dõi cùng lần triển khai.
