# Thông báo hệ thống theo vai trò

Trong Operations Web, Admin và CSKH mở **Thông báo hệ thống**, chọn **Khách hàng** hoặc **Tài xế**, nhập tiêu đề và nội dung rồi xác nhận gửi. Lịch sử hiển thị nội dung, vai trò nhận, người gửi, thời điểm gửi và số tài khoản đã nhận bản ghi trong hộp thư. Số tài khoản nhận được chốt lúc gửi và độc lập với số lượt đọc. Customer và Driver xem thông báo trong mục chuông của ứng dụng.

## Mặc định và phân quyền

- Mỗi lần gửi chọn một vai trò. Hệ thống lấy danh sách tài khoản của vai trò đó khi gửi. Tài khoản tạo sau đó nhận các lượt gửi tiếp theo.
- Tiêu đề tối đa 120 ký tự và nội dung tối đa 2.000 ký tự. Khi vai trò chưa có tài khoản, ứng dụng báo rõ và giữ bản soạn.
- Supabase kiểm tra quyền Admin hoặc CSKH còn hiệu lực ở cả RPC gửi và RPC lịch sử. Bảng riêng private.system_announcements giữ bản ghi của lượt gửi và danh tính người gửi tại thời điểm gửi. Bảng public.notifications tiếp tục giữ bản ghi từng người nhận, trạng thái đã đọc và cập nhật Realtime.
- Một giao dịch tạo lịch sử và các bản ghi nhận. Nếu trình duyệt chưa xác nhận được kết quả, gửi lại với cùng nội dung và vai trò dùng lại mã yêu cầu trong phiên soạn. Kênh nhận là hộp thư trong ứng dụng.

## Deploy và kiểm tra

1. Áp dụng migration 20261125042526_system_announcements.sql trước khi phát hành Operations Web. Tính năng dùng cấu hình Supabase, JWT và Realtime hiện có. Thư viện uuid tạo mã chống gửi trùng.
2. Chạy supabase/tests/system_announcements_regression.sql trong môi trường xác minh. Script rollback dữ liệu thử. Chạy thêm system_announcements_test.dart của Operations Web và các test hộp thư của giaohang_mobile.
3. Trên môi trường demo, đăng nhập một tài khoản Admin hoặc CSKH và một tài khoản của mỗi vai trò nhận. Gửi nội dung thử và đối chiếu lịch sử, mục chuông và trạng thái đã đọc.

Khi gửi lỗi mạng, giữ nguyên bản soạn rồi thử lại. Khi lỗi phân quyền, kiểm tra vai trò và phiên đăng nhập. Khi app nhận chưa hiện thông báo, mở lại mục chuông để tải hộp thư và kiểm tra kết nối Realtime. Nếu cần tạm dừng tính năng phía vận hành, có thể quay về bản Operations Web trước đó và giữ dữ liệu đã gửi.

[Mẫu Stitch](https://stitch.withgoogle.com/projects/6519916021380381731)
