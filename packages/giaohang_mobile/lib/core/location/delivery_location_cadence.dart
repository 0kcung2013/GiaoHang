import 'driver_motion.dart';
import 'location_ingest_config.dart';

/// Separate instances gate the network upload and the customer's broadcast.
/// Monitoring and on-device navigation still receive each eligible fix.
class DeliveryLocationCadence {
  DriverMotion _motion = DriverMotion();
  String? _order;
  DateTime? _sentAt;

  bool shouldSend({
    required String order,
    required double lat,
    required double lng,
    required double accuracy,
    required DateTime capturedAt,
    required bool force,
    double? speed,
  }) {
    if (_order != order) {
      _order = order;
      _motion = DriverMotion();
      _sentAt = null;
    }
    _motion.observe(
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      capturedAt: capturedAt,
      speed: speed,
    );
    final interval = _motion.stopped
        ? LocationIngestConfig.stoppedInterval
        : LocationIngestConfig.navigationMinInterval;
    if (!force &&
        _sentAt != null &&
        capturedAt.difference(_sentAt!) < interval) {
      return false;
    }
    _sentAt = capturedAt;
    return true;
  }
}
