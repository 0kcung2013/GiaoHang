# Rút tiền mô phỏng cho tài xế

Trong **Ví & Thu nhập → Ví**, chọn **Rút tiền · Mô phỏng**, nhập số tiền rồi chọn **Xác nhận rút mô phỏng**. Hộp nhập hiển thị số dư demo trước và sau khi rút. Sau khi xác nhận, mục **Lịch sử ví mô phỏng** xuất hiện ngay dưới thẻ ví và hiển thị số tiền rút, thời điểm cùng số dư demo còn lại.

Mỗi lần khởi tạo màn Ví bắt đầu với 500.000đ demo. Giao dịch được giữ trong bộ nhớ của màn hình và sẽ đặt lại nếu tải lại ứng dụng hoặc khởi tạo lại màn. Số tiền hợp lệ từ 1đ đến số dư demo còn lại. Có thể mở lại màn rút để xem số dư sau nhiều giao dịch.

Luồng chạy ở Flutter và chỉ ghi vào danh sách mô phỏng trong bộ nhớ. Số dư thật, lịch sử thật và thu nhập đọc từ luồng ví hiện hành. Tính năng dùng bộ định dạng VND và token giao diện hiện có. Không cần migration, secret, cấu hình payOS hoặc bước deploy backend.

Chạy `flutter test test/driver_demo_withdrawal_test.dart test/driver_finance_stitch_ui_test.dart` trong package `giaohang_mobile` để kiểm tra số dư, lịch sử, số tiền vượt hạn mức và kích thước màn hình.

[Mẫu Stitch](https://stitch.withgoogle.com/projects/5386469776418721388)
