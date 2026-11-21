abstract final class DriverPresenceStrings {
  static const gpsUnavailable = 'Bật GPS, cấp quyền vị trí rồi thử lại.';
  static const permissionDenied =
      'Quyền vị trí bị chặn. Cho phép vị trí cho trang này rồi thử lại.';
  static const serviceDisabled =
      'Dịch vụ vị trí của thiết bị đang tắt. Bật lại rồi thử lại.';
  static const gpsTimedOut =
      'Chưa có vị trí sau 8 giây. Kiểm tra định vị của thiết bị rồi thử lại.';
  static const onlineTimedOut =
      'Chưa lấy được vị trí hiện tại. Kiểm tra định vị rồi thử lại.';
  static const retryOnlinePosition = 'Thử lại vị trí';
  static const positionUnavailable =
      'Thiết bị hoặc trình duyệt chưa cung cấp được vị trí. Kiểm tra dịch vụ định vị rồi thử lại.';
  static const inaccurate = 'Vị trí chưa đủ chính xác.';
  static const stalePosition = 'Vị trí đã cũ. Chờ vị trí mới rồi thử lại.';
  static const positionClockMismatch =
      'Thời gian vị trí không hợp lệ. Kiểm tra ngày giờ tự động trên thiết bị rồi thử lại.';
  static const invalidPosition =
      'Tọa độ vị trí không hợp lệ. Thử lấy lại vị trí.';
  static const unknownAccuracy =
      'Thiết bị chưa cung cấp độ chính xác vị trí. Thử lấy lại vị trí.';

  static String measuredInaccuracy({
    required int meters,
    required int limit,
    required bool isWeb,
  }) =>
      '$inaccurate Sai số $meters m, cần tối đa $limit m. '
      '${isWeb ? 'Trình duyệt máy tính có thể chỉ định vị gần đúng. Kiểm tra quyền vị trí hoặc thử trên điện thoại.' : 'Bật vị trí chính xác trên thiết bị rồi thử lại.'}';
}
