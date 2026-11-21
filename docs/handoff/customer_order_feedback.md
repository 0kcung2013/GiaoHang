# Thời hạn phản hồi sau khi giao hàng

Khách có 168 giờ tính từ `orders.actual_delivered_at` để gửi đánh giá tài xế hoặc mở hồ sơ mới từ đơn đã giao. Ngay tại mốc hết hạn, hệ thống chặn gửi đánh giá, báo cáo sự cố và yêu cầu CSKH mới gắn với đơn. Với đơn cũ thiếu giờ giao thành công, hệ thống đóng quyền gửi mới vì thiếu mốc tính hạn. Khách vẫn xem đánh giá đã gửi, mở hồ sơ hiện có và tiếp tục trao đổi với CSKH theo trạng thái hồ sơ.

Chi tiết đơn và Theo dõi đơn dùng cùng quy tắc hiển thị. Flutter dùng thời gian thiết bị để cập nhật nút và hiển thị ngày giờ hết hạn. Database quyết định nhận hay từ chối thao tác gửi bằng giờ máy chủ. Chi tiết đơn đưa nút theo dõi hoặc phản hồi lên trên và thu gọn hàng hóa, địa chỉ, thanh toán, ảnh bàn giao và lịch sử thành các mục mở khi cần.

## Triển khai và kiểm tra

1. Kiểm tra migration history của môi trường đích theo quy trình Supabase của dự án. Áp dụng `20261119065356_customer_order_feedback_window.sql` trước khi phát hành Customer app.
2. Migration thêm ba trigger kiểm tra khi tạo bản ghi trong `reviews`, `risk_reports` và `support_tickets`. Dùng các bảng và RPC hiện có. Tính năng dùng cấu hình Supabase hiện tại, không cần thêm secret, biến môi trường hay dependency.
3. Chạy kiểm tra SQL bằng `node tool/customer_order_feedback_window_test.mjs <đường-dẫn-pglite>/dist/index.js` từ thư mục gốc. Fixture PostgreSQL cô lập kiểm tra trước và tại mốc 168 giờ, đơn thiếu thời điểm giao, báo cáo khi đang giao và cập nhật hồ sơ đã mở.
4. Chạy `flutter test test/customer_order_detail_sheet_test.dart test/review_flow_test.dart test/risk_report_entry_points_test.dart test/customer_order_help_flow_test.dart` từ `packages/giaohang_mobile`.

Nếu giờ trên thiết bị lệch, thao tác gửi có thể trả thông báo hết hạn ngay cả khi nút vẫn hiện. Kiểm tra `actual_delivered_at` và đồng hồ thiết bị. Khi cần khôi phục quyền mở phản hồi trong sự cố rollout, bỏ ba trigger bằng migration sửa tiếp và phát hành bản Customer app với quy tắc hiển thị tương ứng. Giữ các bản ghi hồ sơ và đánh giá đã ghi nhận.
