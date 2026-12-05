# Trao đổi giữa khách và tài xế theo đơn

Chat hiện có theo mã đơn dùng được ở chặng lấy và chặng giao trên Customer và
Driver. Customer mở nút **Nhắn tin** trong thẻ tài xế ở chi tiết đơn hoặc màn
Theo dõi. Driver mở **Chi tiết đơn → Gọi điện → Nhắn người gửi** hoặc nút báo
tin mới. **Chi tiết đơn → Hỗ trợ** có mục trao đổi với CSKH và báo sự cố.
“Nhắn người gửi” là chat với tài khoản tạo đơn. Tài xế vẫn chọn người gửi hoặc
người nhận trong hộp gọi mô phỏng.

## Phản hồi nhanh

- Chặng lấy: tài xế gửi **Tôi đã đến điểm lấy hàng.** Khách chọn **Hàng đã sẵn
  sàng.** hoặc **Vui lòng chờ tôi 5 phút.**
- Chặng giao: tài xế gửi **Tôi đã đến điểm giao hàng.** Khách chọn **Người nhận
  có thể nhận hàng.** hoặc yêu cầu chờ. Khi nhận yêu cầu chờ, tài xế có nút
  **Tôi sẽ chờ bạn.** Phản hồi nhanh gửi văn bản vào chat và không xác nhận mốc
  giao nhận, đổi địa chỉ, sửa phí hoặc kéo dài hạn giao.
- Khi đơn kết thúc, chat chỉ đọc. Customer xem từ chi tiết đơn nếu còn thông
  tin tài xế. Driver mở **Đơn hàng → Hoàn tất → Xem tin nhắn**. Thời hạn
  lưu chat và quyền dữ liệu của backend vẫn theo quy định hiện có.
- Màn chat mở với tài xế đang hiển thị. Sau khi đổi tài xế, màn đang mở dừng
  gửi khi tải lại được phân công mới. Ứng dụng kiểm tra lại phân công ngay
  trước khi gửi. Quyền đọc và ghi vẫn do RLS theo mã đơn quyết định, kể cả
  quyền xem tin trước đó khi mở lại từ phân công mới. Không có nhật ký hội
  thoại riêng cho từng lượt phân công.

## Gửi bằng chứng cho CSKH

Khi có tin nhắn đã lưu, nút lá cờ **Gửi tin nhắn cho CSKH** mở bảng chọn tối đa
20 tin. **Tiếp tục báo sự cố** mở form hiện có với các tin được chọn. Người
dùng chọn lý do, nhập mô tả, bổ sung bằng chứng theo điều kiện và xác nhận gửi.
CSKH mở báo cáo trong **Sự cố** để xem ảnh chụp nội dung các tin đã chọn. Nếu
đóng form trước khi gửi, báo cáo chưa được tạo.

## Setup và kiểm tra

- Dùng cấu hình Supabase, Realtime, quyền `order_messages` và RPC báo cáo
  sự cố hiện có. Không có migration, biến môi trường, secrets hoặc package mới.
  Cần chạy lại hoặc cập nhật bản Customer và Driver để dùng giao diện này.
- Từ `packages/giaohang_mobile`, chạy
  `flutter test test/order_contact_chat_sheet_test.dart test/order_contact_history_test.dart test/order_contact_transport_test.dart test/driver_message_alert_visibility_test.dart test/risk_report_sheet_test.dart`.
- Kiểm thử thủ công bằng một tài khoản khách, một tài xế đã duyệt và một tài
  khoản CSKH trên cùng môi trường. Tạo và nhận đơn thử. Đổi qua chặng giao,
  gửi phản hồi hai chiều, gửi một tin đã chọn sang báo cáo, rồi hoàn tất đơn
  và đối chiếu chế độ chỉ đọc.
- Nếu ô gửi bị khóa, kiểm tra đơn đang ở chặng nào và tài xế đang được phân
  công. Nếu popup tin mới không hiện, mở chat trong chi tiết đơn và kiểm tra
  Realtime của `order_messages`. Nếu gửi báo cáo bị từ chối, tải lại đơn và
  đối chiếu lý do, trạng thái và bằng chứng bắt buộc. Nếu tin nhắn đã hết hạn,
  mở lại bộ chọn và chọn tin còn tồn tại.
