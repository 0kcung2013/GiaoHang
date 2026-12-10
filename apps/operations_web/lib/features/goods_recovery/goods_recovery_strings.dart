abstract final class GoodsRecoveryStrings {
  static const title = 'Truy thu hàng hóa';
  static const approvalsTab = 'Xác nhận truy thu';
  static const appealsTab = 'Kháng cáo';
  static const pendingApproval = 'Chờ duyệt';
  static const approved = 'Đã xác nhận';
  static const pendingAppeals = 'Có kháng cáo';
  static const appealsForAdmin = 'Chờ Admin duyệt';
  static const appealsForSupport = 'Chờ CSKH';
  static const resolvedAppeals = 'Đã xử lý';
  static const mine = 'Hồ sơ tôi lập';
  static const all = 'Tất cả';
  static const refresh = 'Tải lại';
  static const close = 'Đóng';
  static const empty = 'Chưa có hồ sơ trong bộ lọc này.';
  static const retry = 'Không tải được. Thử lại';
  static const appealNotices = 'Thông báo truy thu và kháng cáo';
  static const loadingNotices = 'Đang tải thông báo…';
  static const noUnreadNotices = 'Không có thông báo chưa đọc.';
  static const viewNotice = 'Xem hồ sơ';
  static const previous = 'Trang trước';
  static const next = 'Trang sau';
  static String page(int page) => 'Trang $page';
  static String orderAndDriver(Object? code, Object? driver) =>
      'Đơn $code · $driver';
}
