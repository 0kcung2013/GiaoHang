# Không gian làm việc CSKH

## Công việc

- CSKH đăng nhập vào `/support-home`. Màn **Công việc** hiển thị chat hỗ trợ có đơn và chat hỗ trợ chung trong một hàng đợi. Các luồng Sự cố, Giám sát và Đánh giá tiếp tục mở từ menu.
- Bốn nhóm là **Chưa tiếp nhận**, **Tôi cần xử lý**, **Đang chờ** và **Đã kết thúc**. Hai nhóm giữa chỉ hiển thị hồ sơ của nhân viên hiện tại. Việc quá hạn phản hồi và việc còn tối đa 5 phút được đưa lên trước khi sắp xếp theo ưu tiên và thời điểm cập nhật.
- Trên màn rộng, chọn một dòng để mở hồ sơ ngay bên cạnh danh sách. Cột ngữ cảnh xuất hiện cạnh hội thoại khi đủ chiều ngang. Ở khung hẹp, dùng **Về danh sách công việc** để quay lại cùng bộ lọc. Link trực tiếp `/support-ticket/:id` vẫn mở được hồ sơ.
- **Nhận xử lý** dùng lệnh hiện có. Sau khi phản hồi công khai, nhân viên có thể chọn **Chờ người gửi phản hồi** hoặc tiếp tục xử lý. Khi người gửi nhắn lại, lệnh đăng tin nhắn của máy chủ đưa hồ sơ về Đang xử lý và giữ người phụ trách. Để kết thúc, nhân viên nhập kết quả và hoàn tất các nghiệp vụ còn chặn hồ sơ.
- Hàng đợi gộp tín hiệu thay đổi trong 250 ms, giữ kết quả trước đó khi cập nhật lỗi và hiện giờ đọc thành công gần nhất. **Thử lại** kết nối lại nguồn thay đổi nếu luồng gặp lỗi, sau đó đọc lại danh sách. Quay lại tab cũng kích hoạt cập nhật. Giờ đọc gần nhất phản ánh lần tải dữ liệu, không phản ánh trạng thái kết nối socket.
- Giao diện sử dụng RPC và trạng thái hỗ trợ hiện có. Cập nhật Operations Web theo quy trình phát hành thường lệ, không cần thêm cấu hình hay secrets. Chạy `flutter test test/support_workflow_test.dart test/support_home_screen_test.dart test/support_router_test.dart` trong `apps/operations_web`. Kiểm tra trên môi trường thử với hai nhân viên cùng nhận một hồ sơ và với người gửi nhắn lại từ Customer hoặc Driver.
- Chuông hiện có vẫn dùng danh sách yêu cầu chưa tiếp nhận. Việc đưa phản hồi của hồ sơ đã nhận vào chuông CSKH và lưu trạng thái đã đọc qua các phiên thuộc đợt thông báo tiếp theo.

## Các màn chuyên môn hiện có

Menu dẫn tới **Công việc**, **Sự cố**, **Đánh giá xấu**, **Giám sát** và các màn tra cứu.

## Danh sách công việc

- Sự cố và chat có một ô tìm kiếm và ba nhóm: **Cần xử lý**, **Tôi phụ trách**, **Đã xong**.
- Cần xử lý bao gồm mọi hồ sơ chưa kết thúc, cả hồ sơ đã được tiếp nhận.
- Tôi phụ trách chỉ gồm hồ sơ chưa kết thúc được giao cho nhân viên hiện tại.
- Mỗi dòng giữ vấn đề, mã đơn/người gửi, trạng thái, người phụ trách và thời gian.
- Quá hạn, cần Admin và ưu tiên cao vẫn hiện trên hồ sơ; giữ thứ tự ưu tiên hiện có.
- Ghi nhận yêu cầu thủ công là hành động phụ. Tra cứu đơn giữ tìm mã đơn và lọc trạng thái.

## Hồ sơ

- Sự cố có hai phần **Báo cáo** và **Trao đổi**, cạnh phần quyết định xử lý trên màn hình rộng.
- Thông tin đơn, liên hệ, lịch sử, hướng dẫn và dữ liệu đối soát mở khi cần.
- Bằng chứng đã gửi vẫn hiển thị khi xem báo cáo; mục gắn thêm tin nhắn trống nằm trong chi tiết.
- Hồ sơ chat dùng diện tích trang, không lồng thêm hàng chờ và hộp thoại.
- Màn hình ngắn cho phép cuộn hồ sơ; chuyển tab, đổi kích thước và làm mới giữ bản nháp.
- Giữ quyền tiếp nhận/tiếp quản, kiểm tra điều kiện kết thúc, duyệt hoàn và xác nhận bàn giao.

## Để bổ sung sau

Không đưa bảng thống kê, dashboard SLA, nhiều nhóm hàng chờ hoặc bộ lọc mức độ/ưu tiên
lên giao diện CSKH mặc định. Chỉ thêm khi công việc thực tế cần đến.
Giao diện Admin vẫn có bộ công cụ kiểm soát hiện có.

Đợt thu gọn này không đổi route, repository, phân quyền hoặc database.
