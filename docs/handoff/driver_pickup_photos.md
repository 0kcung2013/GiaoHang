# Xác nhận lấy hàng và bộ ảnh kiện hàng

Sau khi kiểm tra kiện hàng, tài xế chụp từ 1 đến 5 ảnh, nhập mã bàn giao 4 số từ
người tạo đơn và bấm **Xác nhận nhận hàng**. Mỗi ảnh có dấu thời gian, vị trí
và địa chỉ theo luồng camera hiện có. Tài xế thấy ảnh xem trước, đếm ảnh và có thể xóa từng tấm trước khi
xác nhận. Khi mã sai, form giữ ảnh và nội dung đã nhập. Khách và CSKH có thể
mở từng ảnh đã lưu trong mục ảnh bàn giao.

## Dữ liệu và triển khai

- Migration `20261119012815_pickup_proof_photos.sql` mở rộng bảng
  `order_delivery_proofs`. Ảnh đầu vẫn là bằng chứng `pickup` mà RPC mã bàn giao
  và các client cũ dùng. Bốn ảnh bổ sung dùng các hàng kế tiếp trong cùng bảng.
  RPC `save_pickup_proofs` khóa đơn, kiểm tra tài xế đang được phân công,
  trạng thái lấy hàng và số ảnh, rồi lưu trọn bộ trong một giao dịch.
- Worker R2 hiện có cấp đường dẫn riêng cho mỗi ảnh lấy hàng mới trong
  `orders/{order_id}/delivery-proofs/pickup/photos/`. Mỗi ảnh tối đa 5 MB,
  định dạng JPEG, PNG hoặc WebP. Vẫn dùng xác thực Supabase JWT, quyền đọc bằng
  chứng theo RLS và URL tải ngắn hạn. Ảnh cũ và luồng giao, hoàn dùng API hiện có.
- Cập nhật Worker `giaohang-r2-gateway` từ `cloudflare/r2_gateway` và áp dụng riêng
  migration đã nêu vào đúng dự án Supabase trước khi cập nhật app tài xế.
  Cập nhật app khách và Operations Web để xem đủ bộ ảnh. Các client dùng
  biến `GIAOHANG_R2_GATEWAY_URL` nếu môi trường dùng gateway riêng. Tái sử dụng
  các bucket binding, biến cấu hình và secrets đã mô tả trong
  [R2 Gateway](../../cloudflare/r2_gateway/README.md).
- Migration và Worker `e016c2bc-315a-4b8a-a408-50f1a04615e0` đã được triển khai
  lên môi trường DATN ngày 2026-11-19. Phiên bản Worker giữ nguyên các cấu hình
  đã có. Kiểm thử camera thật thực hiện khi chạy app tài xế từ mã đã cập nhật.

## Kiểm tra và khôi phục

- Chạy `node --test test/media_evidence.test.js` tại `cloudflare/r2_gateway`.
  Chạy `supabase/tests/pickup_proof_photos.sql` sau khi áp migration trên môi
  trường kiểm thử. Script dùng dữ liệu giả lập và rollback.
- Tại `packages/giaohang_mobile`, chạy `flutter test --no-pub` cho
  `driver_delivery_confirmation_sheet_test.dart`,
  `delivery_proof_pickup_confirmation_test.dart` và
  `customer_delivery_proof_section_test.dart`. Tại `apps/operations_web`, chạy
  `test/support_order_proofs_test.dart`.
- Khi cấu hình môi trường, xác nhận Worker cấp đường dẫn ảnh riêng rồi chạy
  một lượt bằng tài khoản thử nghiệm. Chụp 5 ảnh, thử mã sai, xóa một tấm và
  nhập đúng mã. Kiểm tra tài xế chuyển sang giao hàng và khách, CSKH mở đủ 4 ảnh.
- Nếu mạng lỗi khi lưu, thử lại trong form sẽ dùng lại những ảnh đã tải lên.
  Nếu đóng form trước khi lưu thành công hoặc bỏ ảnh đã tải lên, một số object
  có thể chưa được tham chiếu. Việc dọn các object này thuộc quy trình vận hành
  ảnh riêng.
- Nếu cần quay lại client cũ, giữ migration và ảnh đã lưu để các bộ ảnh hiện
  có vẫn đọc được qua phiên bản giao diện hỗ trợ nhiều ảnh.
