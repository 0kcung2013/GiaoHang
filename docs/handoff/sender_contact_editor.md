# Cập nhật người gửi khi tạo đơn

- Bước thông tin đơn → Người gửi → Cập nhật thông tin: mở form họ tên/số điện thoại ngay trên màn đặt đơn. Khi thiếu liên hệ, phần Người gửi mặc định mở.
- Lưu vào hồ sơ tài khoản bằng `CustomerAccountRepository.save` hiện có; làm mới `customerProfileProvider` và hồ sơ tài khoản để bước xác nhận đọc dữ liệu mới. Không thay email, role, ví hoặc liên hệ của đơn đã tạo.
- Không điều hướng khỏi màn đặt đơn, không reset thông tin kiện hàng/ảnh/địa chỉ. Hủy không ghi; lỗi giữ nội dung để thử lại; đang lưu chặn thao tác lặp và đóng form. Không có snackbar thành công.
- Không thêm dependency, migration, biến môi trường hoặc thao tác deploy backend.
- Kiểm tra: `sender_contact_editor_test.dart`, `customer_account_repository_test.dart`; kiểm tra màn ngắn với chữ lớn/bàn phím. Nếu lưu lỗi, thử lại tại form; không giả định dữ liệu đã được ghi thành công.
