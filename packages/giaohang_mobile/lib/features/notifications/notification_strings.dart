class NotificationStrings {
  NotificationStrings._();

  static const screenTitle = 'Thông báo';
  static const signInRequired = 'Vui lòng đăng nhập.';
  static const markAllRead = 'Đọc tất cả';
  static const retry = 'Thử lại';
  static const allFilter = 'Tất cả';
  static const unreadFilter = 'Chưa đọc';
  static const actionRequiredSection = 'Cần xử lý';
  static const recentSection = 'Cập nhật gần đây';
  static const newLabel = 'Mới';
  static const viewOrder = 'Xem đơn hàng';
  static const previousUpdates = 'Cập nhật trước đó';
  static const updatesSuffix = 'cập nhật';
  static const justNow = 'Vừa xong';
  static const close = 'Đóng';

  static const loadErrorTitle = 'Không tải được thông báo';
  static const loadErrorMessage =
      'Kết nối đang gián đoạn. Vui lòng thử lại sau ít phút.';
  static const markReadError = 'Chưa thể cập nhật trạng thái đã đọc.';

  static const emptyTitle = 'Mọi thứ đã gọn gàng';
  static const emptyMessage =
      'Các cập nhật quan trọng về đơn hàng sẽ xuất hiện tại đây.';
  static const unreadEmptyTitle = 'Không có mục chưa đọc';
  static const unreadEmptyMessage = 'Bạn đã xem hết các cập nhật quan trọng.';

  static const notificationTooltip = 'Thông báo';

  static String unreadSupportMessages(int count) =>
      'Có $count tin nhắn chưa đọc từ CSKH';
}
