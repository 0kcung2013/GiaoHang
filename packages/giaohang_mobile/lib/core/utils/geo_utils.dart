import 'package:latlong2/latlong.dart';

/// Tiện ích khoảng cách địa lý (Haversine).
class GeoUtils {
  GeoUtils._();

  static const Distance _distance = Distance();

  /// Khoảng cách mét giữa 2 điểm (lat/lng).
  static double distanceMeters({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
  }) {
    return _distance.as(
      LengthUnit.Meter,
      LatLng(fromLat, fromLng),
      LatLng(toLat, toLng),
    );
  }

  /// Offset test 3 tài xế / 1 vị trí GPS thật.
  ///
  /// Bật mặc định trên Web và bản cài Android để các tài khoản demo có cùng
  /// hành vi khi trình diễn. Có thể tắt rõ ràng cho bản production bằng:
  /// `--dart-define=ENABLE_TEST_DRIVER_OFFSETS=false`.
  static const bool enableTestDriverOffsets = bool.fromEnvironment(
    'ENABLE_TEST_DRIVER_OFFSETS',
    defaultValue: true,
  );

  /// Ba GPS cố định phục vụ trình diễn ở TP.HCM.
  ///
  /// Cả ba trong 2 km đường bộ đến điểm lấy của tuyến mẫu ETA (GH-10643).
  /// Khoảng cách tăng theo `taixe` → `taixe2` → `taixe3` để demo chuyển đơn
  /// lần lượt, không bị loại khỏi danh sách mời vì tọa độ quá xa.
  static const Map<String, LatLng> testDriverDemoPositions = {
    'taixe@gmail.com': LatLng(10.8905489, 106.7029642),
    'taixe2@gmail.com': LatLng(10.8915997, 106.703963),
    'taixe3@gmail.com': LatLng(10.892724, 106.7048774),
  };

  // Preserve the spacing of the current-GPS demo across changes to the fixed route.
  static const _currentPositionOffsets = {
    'taixe2@gmail.com': (latitude: 0.001386, longitude: 0.000391),
    'taixe3@gmail.com': (latitude: 0.002770, longitude: 0.000807),
  };

  /// Tài khoản có được cấu hình offset demo hay không.
  static bool hasConfiguredTestDriverOffset(String? email) {
    final key = email?.trim().toLowerCase();
    return key != null && testDriverDemoPositions.containsKey(key);
  }

  /// Tài khoản có đang được áp offset demo hay không.
  static bool hasTestDriverOffset(String? email) {
    return enableTestDriverOffsets && hasConfiguredTestDriverOffset(email);
  }

  /// Áp vị trí GPS demo cố định theo email tài xế (nếu bật flag + có mapping).
  static LatLng applyTestDriverOffset({
    required String? email,
    required double lat,
    required double lng,
  }) {
    if (!enableTestDriverOffsets) return LatLng(lat, lng);
    final key = email?.trim().toLowerCase();
    if (key == null || key.isEmpty) return LatLng(lat, lng);
    return testDriverDemoPositions[key] ?? LatLng(lat, lng);
  }

  /// Offset the current device GPS independently of the fixed HCM demo points.
  /// Driver 1 is the anchor; driver 2/3 stay approximately 160/320m from it.
  static LatLng applyCurrentPositionDriverOffset({
    required String? email,
    required double lat,
    required double lng,
  }) {
    if (!enableTestDriverOffsets) return LatLng(lat, lng);
    final offset = _currentPositionOffsets[email?.trim().toLowerCase()];
    if (offset == null) return LatLng(lat, lng);
    return LatLng(lat + offset.latitude, lng + offset.longitude);
  }
}
