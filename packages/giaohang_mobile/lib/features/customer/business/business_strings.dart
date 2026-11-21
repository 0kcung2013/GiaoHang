abstract final class BusinessText {
  static const title = 'Doanh nghiệp';
  static const invitationTitle = 'Lời mời doanh nghiệp';
  static const waiting = 'Chờ lời mời';
  static const invitationReady = 'Lời mời của bạn';
  static const waitingHint =
      'Chủ doanh nghiệp mời bạn bằng email đăng ký bên dưới.';
  static const reload = 'Tải lại lời mời';
  static const chooseAgain = 'Chọn lại loại tài khoản';
  static const signOut = 'Đăng xuất';
  static const support = 'Hỗ trợ';
  static const employees = 'Nhân viên';
  static const employeeActivity = 'Hoạt động nhân viên';
  static const manageEmployees = 'Quản lý nhân viên';
  static const todayOrders = 'Đơn tạo hôm nay';
  static const noTodayOrders = 'Chưa có đơn doanh nghiệp hôm nay.';
  static const noActiveEmployees = 'Chưa có nhân viên đang hoạt động.';
  static const refreshTodayOrders = 'Làm mới đơn hôm nay';
  static const viewAll = 'Xem tất cả';
  static const loading = 'Đang tải dữ liệu';
  static const owner = 'Chủ doanh nghiệp';
  static const formerEmployee = 'Nhân viên trước đây';
  static const today = 'Hôm nay';
  static const thisMonth = 'Tháng này';
  static const filters = 'Bộ lọc';
  static const dateRangeLimit = 'Chọn khoảng thời gian tối đa 366 ngày.';
  static const orderList = 'Danh sách đơn';
  static const transactionList = 'Giao dịch';
  static const reserved = 'Đang giữ';
  static const serviceFees = 'Phí giao và dịch vụ';
  static const close = 'Đóng';
  static const management = 'Quản lý doanh nghiệp';
  static String ordersLoaded(int count, bool more) =>
      '${more ? 'Đã tải ' : ''}$count đơn';
  static String recordsLoaded(int count, bool more) =>
      '${more ? 'Đã tải ' : ''}$count bản ghi';
  static String employeeCount(int count) => '$count nhân viên';
  static String orderServiceFees(String amount) =>
      'Phí giao và dịch vụ · $amount';
  static const invite = 'Mời nhân viên';
  static const email = 'Email tài khoản nhân viên';
  static const accept = 'Tham gia';
  static const decline = 'Từ chối';
  static const revoke = 'Thu hồi';
  static const cancel = 'Hủy';
  static const pending = 'Chờ chấp nhận';
  static const active = 'Đang hoạt động';
  static const noMembers = 'Chưa có nhân viên';
  static const noInvitations = 'Chưa có lời mời doanh nghiệp';
  static const memberHint =
      'Đơn mới thuộc doanh nghiệp. Thanh toán bằng ví chính.';
  static const orders = 'Đơn doanh nghiệp';
  static const transactions = 'Dòng tiền';
  static const audit = 'Lịch sử đối chứng';
  static const mainWallet = 'Ví chính · Doanh nghiệp';
  static const walletHint =
      'Xác nhận bằng PIN của bạn. Phí được trừ từ ví doanh nghiệp.';
  static const loadError = 'Không tải được dữ liệu. Vui lòng thử lại.';
  static const actionError =
      'Không thực hiện được. Kiểm tra email và quyền doanh nghiệp rồi thử lại.';
  static const retry = 'Thử lại';
  static const empty = 'Chưa có dữ liệu trong khoảng thời gian này';
  static const more = 'Xem thêm';
  static const allEmployees = 'Tất cả người tạo';
  static const dateRange = 'Khoảng thời gian';
  static const revokeHint =
      'Nhân viên sẽ không thể tạo đơn mới bằng ví doanh nghiệp. Đơn và giao dịch đã phát sinh vẫn được lưu để đối chứng.';
  static const invalidEmail = 'Nhập email hợp lệ';
}
