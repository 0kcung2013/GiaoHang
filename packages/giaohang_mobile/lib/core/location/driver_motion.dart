import 'dart:math' as math;

import '../utils/geo_utils.dart';
import 'location_ingest_config.dart';

/// Uses capture times so replayed fixes cannot count towards stopping.
class DriverMotion {
  ({double lat, double lng, double accuracy, DateTime at})? _anchor;
  DateTime? _last;
  int _fastSamples = 0;
  bool stopped = false;

  void observe({
    required double lat,
    required double lng,
    required double accuracy,
    required DateTime capturedAt,
    double? speed,
  }) {
    if (_last != null && !capturedAt.isAfter(_last!)) return;
    final sample = (lat: lat, lng: lng, accuracy: accuracy, at: capturedAt);
    if (_last == null ||
        capturedAt.difference(_last!) > LocationIngestConfig.stoppedInterval) {
      // After a gap compare against the parked location to detect departure.
      if (!stopped) _anchor = sample;
      _fastSamples = 0;
    }
    _last = capturedAt;
    final anchor = _anchor!;
    final distance = GeoUtils.distanceMeters(
      fromLat: anchor.lat,
      fromLng: anchor.lng,
      toLat: lat,
      toLng: lng,
    );
    final speedKmh = speed != null && speed.isFinite && speed >= 0
        ? speed * 3.6
        : null;
    _fastSamples = (speedKmh ?? 0) >= 5 ? _fastSamples + 1 : 0;
    final noise = math.max(5.0, math.max(anchor.accuracy, accuracy));
    if (_fastSamples >= 2 || distance > noise) {
      stopped = false;
      _anchor = sample;
    } else if ((speedKmh ?? 0) > 2 || distance > 5) {
      if (!stopped) _anchor = sample;
    } else if (capturedAt.difference(anchor.at) >=
        LocationIngestConfig.stoppedInterval) {
      stopped = true;
    }
  }
}
