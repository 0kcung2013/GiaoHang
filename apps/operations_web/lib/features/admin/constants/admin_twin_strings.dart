/// Chuỗi hiển thị và nhãn của Admin Digital Twin.
abstract final class AdminTwinStrings {
  static const bannerTitle = 'TRUNG TÂM ĐIỀU HÀNH QUẢN TRỊ';
  static const bannerSubtitle =
      'ADMIN DIGITAL TWIN · TOÀN CẢNH HỆ THỐNG GIAO HÀNG';
  static const live = 'TRỰC TIẾP';
  static const connecting = 'ĐANG KẾT NỐI';
  static const retrying = 'CHỜ ĐỒNG BỘ';
  static const snapshot = 'BẢN CHỤP DỮ LIỆU';
  static const backToNational = 'Về tổng quan toàn quốc';
  static const national = 'Toàn quốc';
  static const provinceMainland = 'Vùng chính';
  static const provinceFullExtent = 'Toàn địa giới';
  static const retry = 'Thử lại';
  static const provinceDataScope =
      'Số liệu theo các điểm có tọa độ trong bản chụp của khoảng thời gian đang xem.';
  static const ranges = <String, String>{
    'today': 'Hôm nay',
    '7d': '7 ngày',
    '30d': '30 ngày',
    'all': 'Tất cả',
  };
  static const stageBadge = '4D DIGITAL TWIN · 6 PHÂN HỆ VẬN HÀNH';
  static const stageHint = 'Nhấn vào một phân hệ để mở màn quản trị tương ứng.';
  static const coreLabel = 'ĐIỀU HÀNH';
  static const coreStable = 'Hệ thống ổn định';
  static const open = 'Mở';
  static const loading = 'Đang đồng bộ Digital Twin…';
  static const failed =
      'Chưa tải được dữ liệu Digital Twin. Các chỉ số quản trị phía trên vẫn hiển thị.';
  static const noData = 'Chưa có dữ liệu';
  static const mapTitle = 'BẢN ĐỒ PHÂN BỐ VẬN HÀNH';
  static const mapEmpty = 'Chưa có điểm nào có tọa độ trong mốc đang xem.';
  static const mapOrders = 'Đơn hàng';
  static const mapOrdersLate = 'Đơn trễ hạn';
  static const mapDriverBusy = 'Tài xế bận';
  static const mapDriverFree = 'Tài xế rảnh';
  static const mapTickets = 'Hồ sơ CSKH';
  static const alertsTitle = 'CẢNH BÁO CẦN XỬ LÝ';
  static const alertsEmpty = 'Không có cảnh báo đang mở.';
  static const feedTitle = 'DÒNG SỰ KIỆN THỜI GIAN THỰC';
  static const feedEmpty = 'Chưa có sự kiện trong mốc đang xem.';
  static const hourlyTitle = 'ĐƠN & HỒ SƠ THEO GIỜ';
  static const hourlyOrders = 'Đơn mới';
  static const hourlyTickets = 'Hồ sơ CSKH';
  static const statusTitle = 'PHÂN BỔ TRẠNG THÁI ĐƠN';
  static const paymentsTitle = 'HÌNH THỨC THANH TOÁN';
  static const vehiclesTitle = 'ĐỘI XE ĐÃ DUYỆT';
  static const cargoTitle = 'LOẠI HÀNG PHỔ BIẾN';
  static const riskTitle = 'SỰ CỐ THEO NHÓM';
  static const reviewsTitle = 'CHẤT LƯỢNG DỊCH VỤ';
  static const casesTitle = 'HỒ SƠ CSKH & SỰ CỐ';
  static const supportCases = 'Hồ sơ hỗ trợ';
  static const riskCases = 'Sự cố giao hàng';
  static const selectNode = 'Mở phân hệ';

  static const statusLabels = <String, String>{
    'waiting_pickup': 'Chờ nhận',
    'in_progress': 'Đang thực hiện',
    'delivered': 'Đã giao',
    'late': 'Trễ hạn',
    'cancelled_returned': 'Hủy / hoàn',
  };

  static String synced(String time) => 'Đồng bộ $time';
  static String alertCount(int count) => '$count cảnh báo đang mở';
  static String more(int count) => 'Còn $count mục khác';

  static String payment(String key) => switch (key) {
    'cod:cash' => 'COD · Tiền mặt',
    'prepaid:wallet' => 'Trả trước · Ví',
    'prepaid:vnpay' => 'Trả trước · VNPay',
    _ => key.replaceAll(':', ' · '),
  };

  static String vehicle(String key) => switch (key) {
    'motorbike' || 'Xe máy' => 'Xe máy',
    'car' => 'Ô tô',
    'truck' => 'Xe tải',
    _ => key,
  };

  static String cargo(String key) => switch (key) {
    'food' => 'Đồ ăn',
    'parcel' => 'Bưu kiện',
    'grocery' => 'Tạp hóa',
    'fragile' => 'Dễ vỡ',
    'document' => 'Tài liệu',
    'other' => 'Khác',
    'unclassified' => 'Chưa phân loại',
    _ => key,
  };

  static String risk(String key) => switch (key) {
    'contact_issue' => 'Liên hệ',
    'cargo_issue' => 'Hàng hóa',
    'payment' => 'Thanh toán',
    'delivery_delay' => 'Giao chậm',
    'other' => 'Khác',
    _ => key,
  };

  static String severity(String key) => switch (key) {
    'critical' => 'Nghiêm trọng',
    'high' => 'Cao',
    'warning' => 'Lưu ý',
    _ => 'Thông tin',
  };

  static String statusLabel(String raw) => switch (raw.toLowerCase()) {
    'pending' => 'Chờ xác nhận',
    'confirmed' => 'Chờ tài xế',
    'assigned' => 'Đã nhận đơn',
    'picking_up' => 'Đang lấy hàng',
    'delivering' => 'Đang giao hàng',
    'delivered' => 'Đã giao',
    'cancelled' => 'Đã hủy',
    'returned' => 'Đã hoàn hàng',
    'open' => 'Đang mở',
    'in_progress' => 'Đang xử lý',
    'waiting_admin' => 'Chờ Admin',
    'resolved' => 'Đã xử lý',
    'dismissed' => 'Đã đóng',
    _ => raw,
  };

  static String ago(DateTime? at, DateTime now) {
    if (at == null) return '';
    final diff = now.difference(at);
    if (diff.isNegative) {
      final ahead = at.difference(now);
      if (ahead.inHours >= 24) return 'Chưa giới hạn';
      if (ahead.inSeconds < 60) return 'sắp đến hạn';
      if (ahead.inMinutes < 60) return 'còn ${ahead.inMinutes} phút';
      return 'còn ${ahead.inHours} giờ';
    }
    if (diff.inSeconds < 60) return 'vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }
}
