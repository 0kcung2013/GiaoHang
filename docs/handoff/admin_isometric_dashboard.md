# Dashboard isometric của Admin

Các trang Operations Web dùng cùng bộ chọn hình isometric, trạng thái focus
bằng bàn phím và hiệu ứng hiện nội dung. Giao diện thích ứng theo chiều rộng,
kích thước chữ và tùy chọn giảm chuyển động.

| Tab | Chọn mô hình để |
| --- | --- |
| Người dùng | Xem tất cả tài khoản, lọc khách hàng, tài xế hoặc tài khoản đang khóa. Tìm kiếm và lọc chi tiết vẫn có trong danh bạ. Số trên thẻ lấy từ trang kết quả đã tải. |
| Mã giảm giá | Đi tới danh sách đang phân trang hoặc mở biểu mẫu tạo mã. Mở menu trên từng mã để sửa, tạm dừng, bật lại hoặc xóa theo quyền hiện hành. |
| Sao lưu & khôi phục | Chuyển giữa lịch tự động, danh sách bản sao và yêu cầu khôi phục. Mở chi tiết bản sao đủ điều kiện để gửi yêu cầu. |
| Hành trình | Lọc theo tất cả, đang vận chuyển, đã giao hoặc tạm giữ/hủy/hoàn. Bộ lọc áp dụng cho cả danh sách và bản đồ cùng với tìm kiếm, khoảng ngày đang chọn. |
| Đánh giá xấu | Lọc nhanh giữa cần xử lý, kháng cáo, đánh giá 1★ và đã kết luận; số trên thẻ hiển thị theo phạm vi hiện hành và đồng bộ với biểu đồ, bộ lọc và bảng bên dưới. |
| Sự cố giao hàng | Chuyển nhanh giữa cần can thiệp, quá hạn SLA, chờ Admin và tự động thu hồi; giữ biểu đồ mức độ, chỉ số SLA, thanh tìm kiếm và phân trang bên dưới. |
| Nạp tiền & thanh toán | Lọc nhanh theo tổng dòng tiền (tất cả trạng thái), thành công, đang chờ/cần hoàn và lỗi/hết hạn; tổng giá trị hiển thị ở đầu trang và giữ nguyên biểu đồ, bộ lọc nguồn/ngày và bảng giao dịch. |

Tab Phê duyệt tài xế dùng cùng bộ chọn. Xem chi tiết tại
[Bảng phê duyệt tài xế](admin_driver_approval_dashboard.md).

## Đóng gói và kiểm tra

Ảnh WebP nằm trong `apps/operations_web/assets/admin/` và được đăng ký theo thư
mục trong `apps/operations_web/pubspec.yaml`. Triển khai theo quy trình Operations
Web với API, cấu hình và quyền hiện có. Khi ảnh tải lỗi, thẻ hiển thị biểu tượng
dự phòng. Kiểm tra thư mục ảnh trong gói triển khai nếu gặp tình huống này.

Chạy kiểm thử tập trung từ `apps/operations_web`.

```powershell
flutter test --no-pub test/admin_driver_approval_dashboard_test.dart test/account_controls_test.dart test/delivery_coupons_screen_test.dart test/admin_backup_schedule_dialog_test.dart test/support_journey_workspace_test.dart test/admin_operations_lookup_test.dart
```

Trên Chrome, chọn mô hình tài khoản đang khóa, mở biểu mẫu tạo mã, chuyển giữa ba
mục sao lưu và lọc hành trình. Kiểm tra cả bố cục rộng, bố cục hẹp và thao tác
Tab/Enter. Với Sao lưu & khôi phục, trạng thái worker và dữ liệu lịch sử được lấy
từ cùng nguồn đang dùng trên môi trường. Có thể xác minh các bước điều hướng bằng
dữ liệu mẫu trước khi vận hành với dữ liệu thật.
