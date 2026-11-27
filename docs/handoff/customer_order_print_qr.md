# In phiếu gửi A6 và quét QR qua Wi-Fi

Trong Customer Web, mở chi tiết đơn, chọn **Nhãn dán kiện hàng**, chọn số bản rồi bấm **In phiếu gửi**. Trình duyệt mở hộp thoại in cho phiếu A6 (105 × 148 mm). Có thể chọn máy in hoặc Lưu PDF. Khi trình duyệt hoặc driver máy in có tùy chọn riêng, chọn A6, tỷ lệ 100% và tắt đầu/chân trang. Mỗi bản là một trang.

## Chạy demo trên Windows

1. Kết nối máy tính và điện thoại vào cùng Wi-Fi. Dùng `ipconfig` để lấy IPv4 của card Wi-Fi.
2. Từ thư mục gốc, chạy lệnh dưới đây với IP vừa lấy.

   ```powershell
   powershell -ExecutionPolicy Bypass -File tool/run_customer_web.ps1 -LanAddress 192.168.110.137
   ```

3. Mở địa chỉ mà lệnh hiển thị trên máy tính. Cổng mặc định là 8080 khi có `-LanAddress`. Có thể đổi bằng `-Port`. Đăng nhập bằng tài khoản khách và mở phiếu gửi của một đơn.
4. Dùng camera điện thoại quét QR trên bản xem trước hoặc trên bản in. So mã đơn, trạng thái và số tiền thu hộ với bản xem trước. Trang tóm tắt mở trực tiếp trong trình duyệt điện thoại.

Nếu phiếu thiếu QR, kiểm tra URL đang mở trên máy tính. Từ localhost, Customer Web vẫn in được và hiển thị hướng dẫn mở bằng IP Wi-Fi. Nếu quét ra link nhưng trang không tải, kiểm tra link trực tiếp trên điện thoại, IP/cổng hiện tại, tường lửa Windows và thiết lập cách ly thiết bị của Wi-Fi. Khi IP hoặc cổng đổi, mở lại app tại địa chỉ mới rồi in lại phiếu.

## Dữ liệu và vận hành

QR chứa mã đơn, trạng thái và khoản thu hộ tại thời điểm tạo phiếu trong phần fragment của URL. Trang mở từ QR là bản tóm tắt phục vụ demo và không tra cứu trạng thái mới. Tên, điện thoại, địa chỉ và ghi chú nằm trên phiếu giấy. Link có thể được sao chép hoặc chỉnh sửa, nên thông tin trên trang quét chỉ dùng để đối chiếu khi demo.

Customer Web dựng QR vector bằng `qr` và dùng `web` để mở hộp thoại in của trình duyệt. Trang `web/tra-cuu.html` được phục vụ cùng Customer Web và chạy trực tiếp trên trình duyệt điện thoại. Luồng dùng cấu hình hiện có, không cần migration, deploy backend, secrets hay tài khoản trên điện thoại. Android/iOS có thể xem trước nhãn và hiển thị hướng dẫn mở Customer Web để in.

Mẫu giao diện nằm trong [dự án Stitch](https://stitch.withgoogle.com/projects/662106163729322455).

Từ `packages/giaohang_mobile`, chạy `flutter test test/customer_order_print_label_test.dart test/customer_order_detail_sheet_test.dart` để kiểm tra điểm vào, tỷ lệ A6, nội dung mã, số bản và màn tóm tắt.
