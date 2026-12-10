# Thời hạn phản hồi sau khi giao hàng

Khách có 168 giờ tính từ `orders.actual_delivered_at` để gửi đánh giá tài xế hoặc mở hồ sơ mới từ đơn đã giao. Ngay tại mốc hết hạn, hệ thống chặn gửi đánh giá, báo cáo sự cố và yêu cầu CSKH mới gắn với đơn. Với đơn cũ thiếu giờ giao thành công, hệ thống đóng quyền gửi mới vì thiếu mốc tính hạn. Khách vẫn xem đánh giá đã gửi, mở hồ sơ hiện có và tiếp tục trao đổi với CSKH theo trạng thái hồ sơ.

Chi tiết đơn và Theo dõi đơn dùng cùng quy tắc hiển thị. Flutter dùng thời gian thiết bị để cập nhật nút và hiển thị ngày giờ hết hạn. Database quyết định nhận hay từ chối thao tác gửi bằng giờ máy chủ. Chi tiết đơn đưa nút theo dõi hoặc phản hồi lên trên và thu gọn hàng hóa, địa chỉ, thanh toán, ảnh bàn giao và lịch sử thành các mục mở khi cần.

## Người nhận báo chưa nhận được hàng

- Với đơn đã giao còn trong hạn, Customer mở **Người nhận báo chưa nhận được hàng** từ Chi tiết đơn hoặc Theo dõi đơn. Mã đơn được điền sẵn. Khách gửi mô tả và có thể đính kèm ảnh trong hội thoại CSKH. Gửi lại khi đã có yêu cầu cùng loại đang mở sẽ tiếp tục trong hồ sơ đó.
- Yêu cầu dùng `support_tickets` với mức ưu tiên cao. CSKH mở **Bằng chứng và truy thu** trong phần tra cứu đơn của hồ sơ để đối chiếu ảnh bàn giao, trao đổi với các bên và lập đề xuất nếu xác minh có thiệt hại. Admin duyệt theo [luồng truy thu hiện có](driver_goods_recovery.md). Khách đọc kết quả trong yêu cầu đã gửi.
- Migration `20261208125940_recipient_reports_missing_delivery.sql` giới hạn mỗi người gửi một yêu cầu loại này đang mở trên mỗi đơn và kiểm tra quyền trên đơn, trạng thái đã giao và mốc 168 giờ bằng giờ server. Các cuộc trao đổi đã mở vẫn theo quy tắc hội thoại hiện có khi hết hạn gửi mới.

## Triển khai và kiểm tra

1. Kiểm tra migration history của môi trường đích theo quy trình Supabase của dự án. Áp dụng `20261119065356_customer_order_feedback_window.sql` trước khi phát hành Customer app.
2. Migration thêm ba trigger kiểm tra khi tạo bản ghi trong `reviews`, `risk_reports` và `support_tickets`. Dùng các bảng và RPC hiện có. Tính năng dùng cấu hình Supabase hiện tại, không cần thêm secret, biến môi trường hay dependency.
3. Chạy kiểm tra SQL bằng `node tool/customer_order_feedback_window_test.mjs <đường-dẫn-pglite>/dist/index.js` từ thư mục gốc. Fixture PostgreSQL cô lập kiểm tra trước và tại mốc 168 giờ, đơn thiếu thời điểm giao, báo cáo khi đang giao và cập nhật hồ sơ đã mở.
4. Chạy `flutter test test/customer_order_detail_sheet_test.dart test/review_flow_test.dart test/risk_report_entry_points_test.dart test/customer_order_help_flow_test.dart` từ `packages/giaohang_mobile`.
5. Áp dụng migration riêng của luồng chưa nhận hàng trước khi phát hành Customer và Operations Web. Chạy `supabase/tests/recipient_reports_missing_delivery.sql` để đối chiếu quy tắc trên backend. Script rollback toàn bộ hồ sơ và đơn thử. Chạy `flutter test test/support_workflow_test.dart` từ `apps/operations_web` để kiểm tra mục tra cứu trên hồ sơ CSKH.

Nếu giờ trên thiết bị lệch, thao tác gửi có thể trả thông báo hết hạn ngay cả khi nút vẫn hiện. Kiểm tra `actual_delivered_at` và đồng hồ thiết bị. Khi cần khôi phục quyền mở phản hồi trong sự cố rollout, bỏ ba trigger bằng migration sửa tiếp và phát hành bản Customer app với quy tắc hiển thị tương ứng. Giữ các bản ghi hồ sơ và đánh giá đã ghi nhận.

Nếu cần tạm dừng lối báo chưa nhận hàng, có thể phát hành lại bản Customer trước đó. Các yêu cầu đã gửi vẫn nằm trong hàng đợi CSKH theo mã đơn, cùng hội thoại và bằng chứng đã cung cấp.
