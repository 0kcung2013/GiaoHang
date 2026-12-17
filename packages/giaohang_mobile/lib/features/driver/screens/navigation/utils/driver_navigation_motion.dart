import 'package:latlong2/latlong.dart';

/// Nội suy vị trí chỉ cho lớp hiển thị trên bản đồ điều hướng.
///
/// Chỉ dùng để tiến bước trên tuyến mô phỏng được chọn rõ ràng.
/// GPS thực không bị sửa theo geometry của tuyến.
class DriverNavigationMotion {
  const DriverNavigationMotion._();

  static const defaultSimulationSpeedKmh = 25.0;

  /// Demo playback only: the marker covers N seconds of predicted travel per
  /// real second. ETA, deadlines and the shown AI speed stay unchanged.
  static const playbackRates = [1, 5, 10];
  static const defaultPlaybackRate = 10;
  static int nextPlaybackRate(int rate) {
    final index = playbackRates.indexOf(rate);
    return playbackRates[(index + 1) % playbackRates.length];
  }

  static ({LatLng position, int nextRouteIndex, bool reachedEnd})
  advanceAlongRoute({
    required List<LatLng> route,
    required LatLng current,
    required int nextRouteIndex,
    required double maxDistanceMeters,
  }) {
    if (route.isEmpty) {
      return (position: current, nextRouteIndex: 0, reachedEnd: true);
    }

    var position = current;
    var index = nextRouteIndex.clamp(0, route.length);
    var remainingMeters = maxDistanceMeters.clamp(0, double.infinity);
    const distance = Distance(roundResult: false);

    while (index < route.length) {
      final target = route[index];
      final segmentMeters = distance.as(LengthUnit.Meter, position, target);

      if (segmentMeters <= remainingMeters) {
        position = target;
        remainingMeters -= segmentMeters;
        index++;
        continue;
      }

      if (remainingMeters > 0 && segmentMeters > 0) {
        position = interpolate(
          position,
          target,
          remainingMeters / segmentMeters,
        );
      }
      return (position: position, nextRouteIndex: index, reachedEnd: false);
    }

    return (position: position, nextRouteIndex: index, reachedEnd: true);
  }

  static LatLng interpolate(LatLng from, LatLng to, double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }
}
