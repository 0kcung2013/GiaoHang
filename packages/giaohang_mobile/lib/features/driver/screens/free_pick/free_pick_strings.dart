import 'utils/free_pick_radius.dart';

abstract final class FreePickStrings {
  static const increaseRadius = 'Tăng giới hạn đường đi thêm 500 m';
  static const decreaseRadius = 'Giảm giới hạn đường đi 500 m';
  static const currentLocation = 'Về vị trí hiện tại';
  static const expandToFindOrders = 'Nhấn + để mở rộng phạm vi tìm đơn';
  static const disabledDefault =
      'Cần online, không có đơn hoặc lời mời đang chạy';
  static const offlineStatus = 'Đang offline • Bật online để tìm đơn';
  static const busyStatus =
      'Hoàn tất đơn hoặc lời mời hiện tại để dùng FreePick';
  static const goOnlineHint =
      'Bật trực tuyến để hiển thị vòng bán kính và tìm đơn FreePick.';
  static const goOnlineAction = 'Bật trực tuyến';
  static const goingOnlineAction = 'Đang bật trực tuyến…';

  static String radiusValue(double radiusMeters) =>
      formatFreePickRadius(radiusMeters);

  static String radiusBadge(double radiusMeters) {
    if (radiusMeters <= freePickDefaultRadiusMeters) {
      return 'Phạm vi tìm đơn ≤ ${radiusValue(radiusMeters)}';
    }
    return 'FreePick ≤ ${radiusValue(radiusMeters)} đường đi';
  }

  static String radiusSemantics(double radiusMeters) =>
      'Quãng đường đến điểm lấy tối đa ${radiusValue(radiusMeters)}, '
      'Mỗi đơn áp dụng phạm vi tự chọn đã chốt khi tạo đơn';

  static String loadingWithinRadius(double radiusMeters) =>
      'Đang tìm đơn ≤ ${radiusValue(radiusMeters)} đường đi';

  static String manualOrderCount(int count, double radiusMeters) => count == 0
      ? 'Chưa có đơn tự chọn ≤ ${radiusValue(radiusMeters)} đường đi'
      : '$count đơn • ≤ ${radiusValue(radiusMeters)} đường đi';
}
