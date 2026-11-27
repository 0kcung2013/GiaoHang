import 'package:geolocator/geolocator.dart';

import 'driver_presence_strings.dart';
import 'physical_gps_policy.dart';

/// Preserve the reason a measured fix was rejected instead of calling every
/// failure an accuracy problem. A null message means the capture is usable.
String? onlinePositionRejection(
  Position position, {
  required DateTime now,
  required bool isWeb,
}) {
  if (!position.latitude.isFinite ||
      !position.longitude.isFinite ||
      position.latitude.abs() > 90 ||
      position.longitude.abs() > 180) {
    return DriverPresenceStrings.invalidPosition;
  }
  if (position.timestamp.isBefore(
    now.subtract(PhysicalGpsPolicy.maxCaptureAge),
  )) {
    return DriverPresenceStrings.stalePosition;
  }
  if (position.timestamp.isAfter(now.add(PhysicalGpsPolicy.maxFutureCapture))) {
    return DriverPresenceStrings.positionClockMismatch;
  }
  if (!position.accuracy.isFinite || position.accuracy < 0) {
    return DriverPresenceStrings.unknownAccuracy;
  }
  final accuracyLimit = PhysicalGpsPolicy.onlineAccuracyLimit(isWeb: isWeb);
  if (position.accuracy > accuracyLimit) {
    return DriverPresenceStrings.measuredInaccuracy(
      meters: position.accuracy.ceil(),
      limit: accuracyLimit.round(),
      isWeb: isWeb,
    );
  }
  return null;
}
