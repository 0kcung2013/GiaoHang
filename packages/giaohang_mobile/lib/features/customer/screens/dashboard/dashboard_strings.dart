abstract final class DashboardStrings {
  static const brand = 'GiaoHang';
  static const heroTitle = 'Gửi hàng';
  static const createDelivery = 'Tạo đơn';
  static const pickupPrompt = 'Điểm lấy hàng';
  static const deliveryPrompt = 'Giao đến đâu?';
  static const courierIllustrationAsset =
      'packages/giaohang_mobile/assets/images/customer_home_courier_v2.png';
  static const activeDeliveries = 'Đơn đang hoạt động';
  static const seeAllDeliveries = 'Xem tất cả';
  static const trackDelivery = 'Theo dõi đơn';
  static const noActiveDeliveries = 'Chưa có đơn đang hoạt động';
  static const loadingDeliveries = 'Đang tải đơn hàng';
  static const deliveriesUnavailable = 'Chưa tải được đơn hàng';
  static const retry = 'Thử lại';
  static const loginRequired = 'Vui lòng đăng nhập để xem tổng quan';
  static const loadingDriver = 'Đang tải thông tin tài xế';
  static const driverDetailsUnavailable = 'Chưa có thông tin tài xế';
  static const liveBadge = 'LIVE';
  static const servicePromiseTitle = 'An tâm trên mọi hành trình';
  static const transparentPrice = 'Phí minh bạch';
  static const verifiedDriver = 'Tài xế xác thực';
  static const liveTracking = 'Theo dõi trực tiếp';
  static const customerFallback = 'bạn';
  static const customerInitials = 'KH';

  static String createDeliverySemantics({required bool isFirstDelivery}) {
    return isFirstDelivery
        ? 'Tạo chuyến giao hàng đầu tiên'
        : 'Tạo chuyến giao hàng mới';
  }

  static String avatarSemantics(String name) {
    return 'Ảnh đại diện $name';
  }
}
