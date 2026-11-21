# Ảnh hoàn tất giao hàng

Trong **Hoàn tất đơn hàng**, tài xế chụp từ 1 đến 5 ảnh tại điểm bàn giao.
Mỗi ảnh có dấu thời gian, GPS và địa chỉ. Tài xế có thể xóa từng ảnh và chụp
bổ sung. Màn hình hiện số tiền cần thu từ người nhận nếu có. Khi đã bàn giao
và thu tiền theo đơn, tài xế bấm **Hoàn tất giao hàng**. Nếu gửi thất bại, form
giữ ảnh để thử lại.

Các bước lấy hàng, giao hàng và hoàn hàng xác nhận bằng nút chính. Bước lấy
hàng cần ảnh và mã bàn giao 4 số. Bước giao hàng cần ảnh. Bước hoàn hàng cần
tên người tiếp nhận và ảnh. Thay đổi thao tác trên app tài xế dùng API và cấu
hình hiện có.

## Triển khai

- Áp dụng migration `20261120061121_delivery_proof_photo_sets.sql` và cập nhật
  Worker R2 hiện có từ `cloudflare/r2_gateway` trước khi cập nhật app tài xế.
  RPC `complete_delivery_with_proofs` lưu cả bộ ảnh và gọi luồng hoàn tất đơn
  hiện có trong cùng giao dịch, gồm cập nhật trạng thái, đối soát và ghi nhật ký.
  Ảnh chính giữ stage `delivery`. Các ảnh bổ sung dùng `delivery_2` đến
  `delivery_5` trong cùng bảng `order_delivery_proofs`.
- Worker cấp mỗi ảnh một đường dẫn riêng dưới
  `orders/{order_id}/delivery-proofs/delivery/photos/` khi đơn đang giao và
  thuộc tài xế đang đăng nhập. Mỗi ảnh giới hạn 5 MB, định dạng JPEG, PNG hoặc
  WebP. Tái sử dụng bucket private, cấu hình `GIAOHANG_R2_GATEWAY_URL`, binding
  và secrets hiện có. Xem [cấu hình R2 Gateway](../../cloudflare/r2_gateway/README.md).
- Cập nhật app khách và Operations Web để xem đủ ảnh. Các phiên bản cũ tiếp tục
  dùng ảnh chính. Ảnh một tấm đã ghi trước đây vẫn đọc qua đường dẫn hiện có.
- Ngày 2026-11-20, migration và bản Worker `8db28986-122c-44a7-89cb-e0f7a90d2cbd`
  đã hoạt động trên DATN. Đã chạy kiểm thử SQL bằng dữ liệu giả lập có rollback
  và xác nhận Worker đang phục vụ tại gateway mặc định.

## Kiểm tra và khôi phục

- Chạy `node --test test/media_evidence.test.js` từ `cloudflare/r2_gateway`.
  Chạy `supabase/tests/delivery_proof_photo_sets.sql` sau khi áp migration trên
  môi trường kiểm thử.
- Nếu app báo **Chưa thể lưu ảnh giao hàng**, kiểm tra Worker đang nhận cờ
  `separateDeliveryPhoto` và Supabase có RPC `complete_delivery_with_proofs`.
  Nếu Worker cũ trả đường dẫn `delivery/proof`, app dừng trước khi gửi ảnh
  để tránh ghi đè. Sau khi cập nhật, thử lại trong bảng xác nhận đang mở.
- Kiểm tra `driver_delivery_confirmation_sheet_test.dart`,
  `driver_navigation_four_steps_test.dart`, `return_navigation_resume_test.dart`
  và `customer_delivery_proof_section_test.dart` ở package mobile.
  Kiểm tra `support_order_proofs_test.dart` ở Operations Web.
- Dùng tài khoản thử nghiệm giao một đơn có COD. Kiểm tra số tiền cần thu.
  Chụp 5 ảnh, xóa một ảnh và bấm hoàn tất. Mở đơn ở app khách và CSKH, đối chiếu
  đủ 4 ảnh và trạng thái đơn. Thử lỗi mạng trong lúc gửi rồi thử lại ngay trong form.
- Một lần thử lại trong cùng form dùng lại đường dẫn của những ảnh đã tải lên.
  Ảnh bị bỏ hoặc tải lên trước khi đóng form có thể còn trên R2 mà chưa có bản
  ghi tham chiếu. Xử lý các object này theo quy trình vận hành ảnh hiện có.
  Nếu cần quay lại app tài xế cũ, giữ migration và các ảnh đã lưu.
