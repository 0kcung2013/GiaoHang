abstract final class SystemAnnouncementStrings {
  static const title = 'Thông báo hệ thống';
  static const compose = 'Tạo thông báo';
  static const history = 'Lịch sử thông báo';
  static const audience = 'Vai trò nhận';
  static const customer = 'Khách hàng';
  static const driver = 'Tài xế';
  static const bothRoles = 'Khách hàng & Tài xế';
  static const admin = 'Quản trị viên';
  static const support = 'CSKH';
  static const subject = 'Tiêu đề';
  static const message = 'Nội dung';
  static const requiredSubject = 'Nhập tiêu đề thông báo.';
  static const requiredMessage = 'Nhập nội dung thông báo.';
  static const send = 'Gửi thông báo';
  static const sending = 'Đang gửi…';
  static const cancel = 'Quay lại';
  static const retry = 'Thử lại';
  static const refresh = 'Tải lại lịch sử';
  static const more = 'Xem thêm';
  static const empty = 'Chưa có thông báo nào được gửi.';
  static const loadFailed = 'Chưa tải được lịch sử thông báo.';
  static const sendFailed = 'Chưa xác nhận được kết quả gửi. Hãy thử lại.';
  static const forbidden = 'Tài khoản hiện tại không có quyền gửi thông báo.';
  static const noRecipients = 'Chưa có tài khoản nào thuộc vai trò đã chọn.';
  static const requestConflict = 'Mã gửi đã được dùng. Hãy tạo lại thông báo.';
  static const invalid = 'Kiểm tra vai trò nhận, tiêu đề và nội dung.';

  static String sendTo(String role) => 'Gửi cho ${role.toLowerCase()}';
  static String confirm(String role) =>
      'Thông báo sẽ xuất hiện trong hộp thư của tất cả tài khoản ${role.toLowerCase()} hiện có.';
  static String recipients(int count) => '$count người nhận';
  static String sent(int count) => 'Đã gửi cho $count tài khoản.';
}
