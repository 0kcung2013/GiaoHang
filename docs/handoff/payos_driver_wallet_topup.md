# Nạp ví tài xế qua payOS

Trong GiaoHang Driver, mở **Ví → Nạp tiền**, nhập số tiền và tiếp tục với payOS. Trình duyệt hiển thị nút mở trang thanh toán sau khi đã tạo link. Trang do payOS lưu trữ hiển thị QR chuyển khoản. Khi quay lại Ví, theo dõi giao dịch và số dư qua kết nối ví hiện có.

## Cài đặt

1. Thiết lập kênh thu của dự án ở payOS và thêm các giá trị PAYOS_CLIENT_ID, PAYOS_API_KEY và PAYOS_CHECKSUM_KEY vào Supabase Edge Function Secrets.
2. Áp dụng migration 20261125050419_payos_driver_wallet_topup.sql. Deploy payos-create-wallet-topup với xác thực JWT và payos-wallet-webhook với xác thực chữ ký riêng cho POST.
3. Trong chi tiết kênh thu payOS, lưu **Webhook URL** là https://erlpzwfbpjogvaulcxni.supabase.co/functions/v1/payos-wallet-webhook. payOS gửi một callback mẫu có chữ ký để xác minh URL.
4. Mở lại bản Driver dùng mã nguồn mới. Có thể chạy giao diện ở localhost. URL quay về mặc định hiển thị hướng dẫn quay lại Ví sau khi thanh toán. Đặt PAYOS_WALLET_RETURN_URL nếu cần đưa người dùng về một trang giao diện HTTPS dành riêng cho Driver.

## Xử lý giao dịch

- Server kiểm tra tài xế đã được duyệt và hạn mức nạp trong cấu hình nghiệp vụ. Link payOS mặc định hết hạn sau 15 phút.
- Sổ ví dùng mã loại giao dịch lịch sử vnpay_topup cho nhóm nạp ví để giữ các truy vấn báo cáo hiện hành. Cột provider phân biệt payos và vnpay.
- Webhook xác minh HMAC, lấy trạng thái thanh toán qua API payOS và đối chiếu mã yêu cầu, mã link và số tiền. RPC khóa bản ghi, ghi nhận số tiền một lần và trả về an toàn khi webhook lặp lại. Trang quay về chỉ hiển thị hướng dẫn.
- Các trường hợp thiếu, dư hoặc có trạng thái chưa rõ cần đối chiếu theo mã giao dịch. Dữ liệu chưa xác nhận giữ ở trạng thái đang xử lý và số dư chỉ cập nhật khi xác nhận đủ tiền. Trường hợp lỗi tạo link, hệ thống có thể giữ bản ghi chờ để đối chiếu. Lọc logs theo PAYOS_TOPUP_CREATE_FAILED, PAYOS_WEBHOOK_FAILED hoặc PAYOS_TOPUP_RECONCILIATION_REQUIRED và mã giao dịch.

## Kiểm tra và khôi phục

- Chạy node --test supabase/functions/tests/payos_wallet_test.mjs, Deno check hai Edge Functions và test ví tập trung trong giaohang_mobile.
- Chạy supabase/tests/payos_driver_wallet_topup.sql trên môi trường có tài xế được duyệt. Kiểm thử rollback thay đổi số dư và dùng một mã từ sequence.
- Sau khi payOS xác minh webhook, tạo một link từ Driver demo. Chỉ chuyển số tiền đã được bạn duyệt vì payOS dùng giao dịch thật. Đối chiếu trạng thái thanh toán và một bút toán nạp tương ứng trong lịch sử.
- Khi quay lại bản Driver dùng VNPAY, giữ webhook payOS hoạt động để xử lý các link payOS đã phát hành.

[Mẫu giao diện Stitch](https://stitch.withgoogle.com/projects/4345180993545187111) · [Tài liệu API payOS](https://payos.vn/docs/api/)
