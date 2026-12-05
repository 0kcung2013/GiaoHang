# Mã giảm giá cước giao

## Phần đã chuẩn bị

Operations Web có mục **Admin → Mã giảm giá**. Quản trị viên đặt số tiền
hoặc phần trăm có trần, cước tối thiểu, nhóm khách, thời gian theo giờ Việt Nam
và giới hạn lượt. Màn tạo mã cho xem trước mức giảm trên một cước mẫu. Danh sách
hiển thị lượt dùng, tổng lượt và số tiền giảm đã ghi nhận. Admin có thể tạm dừng
hoặc bật lại mã. Trong menu **Thao tác**, Admin có thể chỉnh sửa điều kiện
hoặc xác nhận xóa mã chưa có lượt giữ hoặc lượt dùng. Lịch sử đã giải phóng
vẫn được giữ để đối soát. Các mã có lịch sử vẫn có thể tạm dừng hoặc bật lại.

Migration `20261202075032_delivery_discount_campaigns.sql` thêm chiến dịch và
lượt dùng vào schema `private`. Chiến dịch có vòng đời độc lập với đơn. Lượt
dùng cần lưu được cả phiên đang chờ thanh toán và đơn đã chốt. Hai bảng bật
RLS và giới hạn truy cập trực tiếp. Các RPC quản trị kiểm tra tài khoản Admin
còn hoạt động. RPC `quote_delivery_coupon` kiểm tra nhóm khách, cước, thời
gian và hạn mức trên máy chủ. Hạn mức nhân viên dùng theo tài khoản chủ.

## Nghiệp vụ cần nối khi triển khai checkout

- Mức giảm trừ vào cước giao. Phí sàn lấy theo cước trước giảm; tài xế nhận
  cước và thu tiền theo hợp đồng đã chốt trên đơn. Cước 20.000đ, phí sàn
  1.000đ, mã giảm 5.000đ thì khách trả trước 16.000đ.
- Luồng giao diện hiện tại dùng Ví/VNPAY khi tiền hàng đã thanh toán và COD
  bằng 0. Mở thêm phương thức trả trước cước đồng thời thu hộ tiền hàng là
  thay đổi hợp đồng thanh toán, cần xác nhận riêng.
- Kiểm tra giá khi áp mã và giữ lượt tại bước xác nhận thanh toán. Giữ lượt
  một lần cùng phiên VNPAY, trả lượt khi phiên thất bại hoặc hết hạn. Chốt
  số tiền giảm khi tạo đơn. Khi callback thành công tới muộn, hoàn số tiền
  thực thu theo cơ chế hoàn tiền đã có.
- Khi hủy trước lấy hàng, trả tiền thực trả và giải phóng lượt. Tìm lại
  tài xế trên cùng đơn phải đọc lại số tiền đã chốt và giữ cùng lượt.
  Chi tiết đơn của Customer và CSKH cần hiện khoản giảm để đối soát.

Màn Customer, giữ lượt từ thanh toán thật, hoàn tiền và phần tra cứu CSKH
đang chờ tích hợp.

## Triển khai mục quản trị

Áp dụng migration `20261202075032_delivery_discount_campaigns.sql` lên đúng
dự án Supabase, sau đó áp dụng `20261202081345_delivery_coupon_admin_edit_delete.sql`
để mở thao tác chỉnh sửa và xóa. Các migration triển khai phần quản trị độc
lập với checkout và yêu cầu PostgREST tải lại schema khi transaction hoàn tất.
Dùng tài khoản Admin đang hoạt động để thao tác. Nếu mã vừa được người khác
cập nhật, tải lại danh sách trước khi mở form sửa hoặc xác nhận xóa lần nữa.

## Kiểm tra phần hiện có

- Từ thư mục gốc, chạy
  `node tool/delivery_discount_campaigns_test.mjs <pglite>/dist/index.js`
  với bản PGlite đã cài. Kịch bản dùng database tạm để kiểm tra quyền,
  điều kiện, mức giảm, giới hạn lượt, chỉnh sửa và xóa mã. Từ `apps/operations_web`, chạy
  `flutter test test/delivery_coupons_screen_test.dart` để kiểm tra quản trị.
- Không cần biến môi trường hay secrets mới cho phần quản trị. RPC dùng
  Supabase hiện có. Nếu API trả `PGRST202`, kiểm tra migration và schema cache
  của dự án mà app đang kết nối. Nếu CLI từ chối kết nối bằng HTTP 403, chạy
  migration bằng tài khoản có quyền quản trị dự án Supabase.
