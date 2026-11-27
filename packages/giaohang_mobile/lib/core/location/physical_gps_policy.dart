/// Reject stale fixes before updating latest position, maps or the history queue.
abstract final class PhysicalGpsPolicy {
  // Discovery may use browser/network positioning. Arrival and monitoring may not.
  static double onlineAccuracyLimit({required bool isWeb}) =>
      isWeb ? 300.0 : 200.0;
  static const deliveryAccuracyMeters = 50.0;
  static const maxCaptureAge = Duration(seconds: 90);
  static const maxFutureCapture = Duration(seconds: 15);
  static bool accepts({
    required DateTime now,
    DateTime? capturedAt,
    double? accuracy,
    bool onlinePresence = false,
    bool isWeb = false,
  }) =>
      (accuracy == null ||
          (accuracy.isFinite &&
              accuracy >= 0 &&
              accuracy <=
                  (onlinePresence
                      ? onlineAccuracyLimit(isWeb: isWeb)
                      : deliveryAccuracyMeters))) &&
      (capturedAt == null ||
          (!capturedAt.isBefore(now.subtract(maxCaptureAge)) &&
              !capturedAt.isAfter(now.add(maxFutureCapture))));
}
