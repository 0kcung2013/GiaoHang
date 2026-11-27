import 'dart:async';
import 'dart:js_interop';

import 'package:geolocator/geolocator.dart';
import 'package:web/web.dart' as web;

/// Use browser milliseconds directly; geolocator_web 4.1.4 converts the
/// plugin timeout to microseconds for this API.
Future<Position> readBrowserFix(Duration timeout) async {
  final result = Completer<Position>();
  web.window.navigator.geolocation.getCurrentPosition(
    ((web.GeolocationPosition fix) {
      final c = fix.coords;
      result.complete(
        Position(
          latitude: c.latitude,
          longitude: c.longitude,
          accuracy: c.accuracy,
          timestamp: DateTime.fromMillisecondsSinceEpoch(fix.timestamp),
          altitude: c.altitude ?? 0,
          altitudeAccuracy: c.altitudeAccuracy ?? 0,
          heading: c.heading ?? 0,
          headingAccuracy: 0,
          speed: c.speed ?? 0,
          speedAccuracy: 0,
        ),
      );
    }).toJS,
    ((web.GeolocationPositionError error) {
      result.completeError(switch (error.code) {
        1 => PermissionDeniedException(error.message),
        3 => TimeoutException(error.message),
        _ => PositionUpdateException(error.message),
      });
    }).toJS,
    web.PositionOptions(
      enableHighAccuracy: true,
      maximumAge: 0,
      timeout: timeout.inMilliseconds,
    ),
  );
  return result.future.timeout(timeout);
}
