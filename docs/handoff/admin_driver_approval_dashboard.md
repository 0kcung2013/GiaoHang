# Bảng phê duyệt tài xế

Admin mở **Phê duyệt tài xế** từ thanh điều hướng Operations Web. Mặc định mở
**Chờ duyệt**. Đường dẫn `/admin-home?section=drivers&view=changes` mở
**Yêu cầu thay đổi**.

| Mô hình | Nội dung |
| --- | --- |
| Đồng hồ cát | Hồ sơ KYC chờ duyệt |
| Khiên dấu kiểm | Tài xế đã duyệt |
| Hồ sơ có dấu X | Hồ sơ KYC đã bị từ chối |
| Hồ sơ có mũi tên vòng | Yêu cầu thay đổi hồ sơ đang chờ xử lý |

Mỗi mô hình là một nút có thể chọn bằng chuột hoặc bàn phím. Danh sách tương ứng
hiện bên dưới. Ba nhóm KYC dùng chung ô tìm theo tên, email hoặc biển số. Nút
**Làm mới** tải lại nhóm đang chọn. Số trên nút **Yêu cầu thay đổi** đếm các yêu cầu
đang chờ hoặc đang áp dụng. Chuyển nhóm dùng hiệu ứng 260 ms và tắt khi hệ điều
hành bật giảm chuyển động.

## Cấu hình và triển khai

Bốn ảnh WebP trong `apps/operations_web/assets/admin/driver_approval/` được đóng
gói qua `apps/operations_web/pubspec.yaml`. Bản cập nhật dùng các API Admin và cấu
hình môi trường hiện có. Triển khai theo quy trình Operations Web.

## Kiểm tra và xử lý sự cố

Chạy từ `apps/operations_web`:

```powershell
flutter analyze --no-pub lib/features/admin/screens/drivers lib/features/admin/constants/admin_strings.dart
flutter test --no-pub test/admin_driver_approval_dashboard_test.dart test/admin_driver_registry_panel_test.dart test/admin_driver_profile_change_ui_test.dart
```

Khi kiểm tra trên trình duyệt, chọn lần lượt bốn mô hình, mở một hồ sơ KYC và một
yêu cầu thay đổi. Nếu ảnh tải lỗi, nút hiện biểu tượng dự phòng và vẫn chọn được.
Kiểm tra đường dẫn WebP trong gói triển khai nếu gặp biểu tượng dự phòng. Nếu danh
sách lỗi, thử **Làm mới** rồi kiểm tra phiên Admin và phản hồi của
`admin_list_drivers` hoặc `driver_profile_change_requests` theo nhóm đang xem.
