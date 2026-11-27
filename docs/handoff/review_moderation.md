# Đánh giá xấu, điểm vi phạm và kháng cáo

Operations Web có mục **Đánh giá xấu** cho CSKH và Admin. Đánh giá mới 1–3 sao
ở cả hai chiều vào hàng đợi. Mỗi lượt đánh giá có một hồ sơ. Đánh giá cũ và
đánh giá 4–5 sao vẫn theo luồng đánh giá hiện có.

1. CSKH nhận hồ sơ, phân loại và mở **Đối chiếu** để xem đơn, mốc giao nhận,
   ảnh, sự cố liên quan hoặc đánh giá chiều ngược lại. **Trao đổi riêng** mở
   hồ sơ hỗ trợ của đúng từng bên. Dùng ghi chú nội bộ của hồ sơ hỗ trợ để
   ghi nhận cuộc gọi hoặc căn cứ chưa thể chia sẻ.
2. CSKH chọn kết quả và ghi căn cứ có thể chia sẻ. Chỉ đánh dấu tài xế chịu
   trách nhiệm khi đã xác minh. Nhập số điểm theo quy định vận hành, hoặc 0
   nếu miễn. Điểm chờ xác minh có giá trị 0. Điểm đã xác nhận tính trong 336 giờ
   từ mốc giao hàng đã lưu, dùng thời điểm đánh giá nếu đơn cũ thiếu mốc giao.
   Việc sửa điểm và kháng cáo có nhật ký trong hồ sơ.
3. Với mất hoặc hư hỏng hàng thuộc trách nhiệm tài xế, nhập số tiền theo thiệt
   hại xác minh, tối đa bằng `goods_value` đã chốt trên đơn. Màn xác nhận hiển
   thị số dư trước/sau và khoản ghi có COD/sự cố của đơn dùng để tránh chi trùng.
   Nếu còn khoản giữ, đối chiếu và xử lý qua luồng Sự cố trước khi ghi nợ. Ví
   có thể âm. Kiểm tra số dư hiện có áp dụng khi nhận đơn mới.
4. Driver App hướng dẫn chụp tại điểm lấy và bàn giao. Tài xế xem tổng điểm
   còn hiệu lực và các quyết định tại **Menu → Điểm vi phạm**. Có thể mở cùng
   nội dung từ **Tài khoản → Điểm vi phạm** hoặc mở chi tiết qua thông báo.
   Tài xế gửi lý do, chọn ảnh giao nhận gốc và có thể gửi thêm ảnh qua hội
   thoại riêng được mở cùng kháng cáo. CSKH dùng tab **Kháng cáo** để xem lại.
   Tài xế nhận kết quả và lý do trong app. Kháng cáo được chấp nhận gỡ điểm, giữ lịch sử và
   đảo khoản ghi nợ của quyết định đúng một lần.

## Dữ liệu và phát hành

- Migration `20261118155736_review_moderation.sql` thêm nghiệp vụ vào hai bảng
  trong schema `private`. `reviews` giữ nội dung và sao gốc. `support_tickets`
  và `case_messages` giữ hội thoại riêng. Bảng quyết định cần vòng đời và quyền
  độc lập với hai bên trò chuyện. Nhật ký quyết định lưu riêng theo từng sự kiện.
- Vai trò `support` và `admin` dùng RPC vận hành. Tài xế chỉ có RPC đọc quyết
  định của chính mình và gửi kháng cáo cho đúng đơn. Hai bảng riêng bật RLS và
  thu hồi quyền đọc/ghi trực tiếp từ client. Ảnh giao nhận dùng tham chiếu và
  URL ký qua API hiện có. Ảnh bổ sung dùng luồng ảnh hội thoại, không cần đổi
  bucket, Worker, Edge Function, biến môi trường hoặc secrets.
- Sổ `driver_wallet_transactions` thêm loại `review_goods_charge` và
  `review_goods_reversal`. `review_goods_charge` có một khóa cho mỗi đơn. Khi
  kháng cáo gỡ vi phạm, bút toán ngược tham chiếu đúng giao dịch ghi nợ.
  Phần chi thêm cho khách hiển thị **Chờ chi trả**. Nguồn ứng và quy trình
  chi trả còn phải chốt, nên phiên bản này ghi nhận khoản phải thu và chưa ghi
  có thêm vào ví khách. Các giao dịch COD và sự cố cũ giữ luồng hiện có.
- Áp dụng migration ở môi trường kiểm thử trước, chạy SQL regression, rồi
  phát hành Operations Web và Driver App. Chỉ đánh giá ghi sau migration tự
  vào hàng đợi. Không backfill điểm, hồ sơ hoặc bút toán.
- Khi dừng rollout, gỡ mục điều hướng và thu hồi quyền thực thi các RPC ghi
  theo migration tiếp theo. Giữ dữ liệu đã ghi để đối soát. Khi cần sửa giao
  dịch đã ghi, sử dụng bút toán điều chỉnh có lý do thay vì sửa số dư trực tiếp.

## Kiểm tra và xử lý sự cố

Tab **Điểm vi phạm** dùng RPC hiện có. Cần chạy lại hoặc phát hành Driver App
để thấy tab mới. Kiểm tra điều hướng và kháng cáo bằng
`driver_shell_screen_test.dart` và `driver_violation_appeal_test.dart` trong
`packages/giaohang_mobile/test`.

| Tình huống | Kiểm tra |
|---|---|
| Màn Đánh giá xấu báo “Không tải được” | Nếu `POST /rest/v1/rpc/list_support_review_cases` trả 404 `PGRST202`, kiểm tra migration `20261118155736` và RPC trên đúng project mà Operations Web đang dùng. Nếu RPC đã có, chạy `NOTIFY pgrst, 'reload schema';` rồi thử lại. |
| Hồ sơ không xuất hiện | Kiểm tra đánh giá được gửi sau migration, số sao 1–3 và đúng bộ lọc. |
| Nhật ký nội bộ hiện lỗi `bool` / `double?` khi mở bằng chứng | Cập nhật Operations Web lên bản tách vùng lưu trạng thái đóng/mở của mục chi tiết khỏi vị trí cuộn của khung hồ sơ. Mở hồ sơ đã kết luận, đóng rồi mở lại **Bằng chứng và lịch sử** và kiểm tra lý do, điểm cùng trạng thái chuyển đổi. |
| Báo dữ liệu vừa thay đổi | Tải lại hồ sơ và số dư rồi xem lại trước khi ghi nợ. |
| Báo đơn còn tiền giữ | Kiểm tra sự cố và bút toán giữ của chính đơn. Lưu kết luận sau khi đã đối soát. |
| Tài xế không mở được ảnh | Kiểm tra ảnh gốc thuộc đúng đơn, quyền của tài xế và đường dẫn ảnh. Yêu cầu nêu lý do vẫn cho gửi kháng cáo khi không có ảnh bổ sung. |
| Tranh chấp số dư | Đối chiếu mã đơn với giao dịch ghi nợ, hoàn trừ và nhật ký xử lý. |

Chạy `flutter test --no-pub test/support_review_audit_storage_test.dart test/support_review_queue_test.dart`
trong `apps/operations_web` để kiểm tra nhật ký và luồng lưu kết luận.

Chạy `supabase/tests/review_moderation_regression.sql` trong môi trường thử.
Kịch bản tạo dữ liệu giả, chạy quyền truy cập, ngưỡng 3 sao, số dư 50.000 ₫
sau ghi nợ 150.000 ₫, kiểm tra ảnh của đúng đơn và hoàn khoản trừ khi gỡ điểm.
Tất cả dữ liệu thử được rollback.
