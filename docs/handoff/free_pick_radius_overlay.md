# Vòng tròn bán kính FreePick

Cập nhật UI ngày 2026-11-21 tại
`packages/giaohang_mobile/lib/features/driver/screens/free_pick/widgets/free_pick_map_canvas.dart`.

- Vòng tròn lấy `driverPosition` làm tâm và `searchRadiusMeters` làm bán kính,
  bật `useRadiusInMeter` để co giãn đúng với zoom bản đồ. Pan bản đồ không đổi tâm GPS.
- Nằm trên lớp tile, dưới marker tài xế/đơn; nền mờ 8%, viền 2dp. Màu lấy từ
  `AppColors.info` ở mức mặc định, `AppColors.accent` khi mở rộng, đồng bộ nhãn.
- Tăng/giảm dùng control và bước 500 m hiện có; mặc định 2 km, tối đa 3 km hoặc
  giới hạn từ snapshot hiện hành. Không có GPS hoặc bán kính không hợp lệ thì không vẽ.
- Đây là vòng tròn theo khoảng cách địa lý để quan sát; điều kiện hiển thị/nhận đơn
  vẫn dùng khoảng cách đường bộ, quyền, snapshot và dịch vụ FreePick hiện có.
  Không đổi thuật toán tìm/phân công, GPS, số lần gọi mạng hoặc nguồn dữ liệu.
- Không thêm chú thích thường trực trong app. Không có migration, dependency,
  biến môi trường hoặc secret mới. Hot reload/restart Driver App để cập nhật;
  khôi phục bằng bản app trước nếu cần, không tác động dữ liệu.

Kiểm tra từ `packages/giaohang_mobile`:

```sh
flutter analyze --no-pub lib/features/driver/screens/free_pick/widgets/free_pick_map_canvas.dart test/free_pick_map_radius_test.dart
flutter test --no-pub test/free_pick_map_radius_test.dart test/free_pick_radius_test.dart
```

Kiểm tra vòng tròn theo nút +/−, đơn vị mét, cập nhật vị trí tài xế, mất GPS,
giới hạn tối đa và marker đơn. Có 320×568 với chữ 160% và 390×844; dùng
`--dart-define=CAPTURE_FREE_PICK_RADIUS=true` để ghi ảnh fixture 2 km/2,5 km
trong `artifacts/free_pick_radius_2km_390.png` và `free_pick_radius_2_5km_390.png`.
Ảnh fixture tắt tile mạng để kiểm tra overlay độc lập. Chưa chạy build phát hành
hoặc kiểm tra end-to-end trên thiết bị thật cho thay đổi UI này.
