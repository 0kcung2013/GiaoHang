import 'dart:async';
import 'dart:js_interop';

import 'package:geolocator/geolocator.dart';
import 'package:web/web.dart' as web;

/// Use browser milliseconds directly; geolocator_web 4.1.4 converts the
/// plugin timeout to microseconds for this API.
///
/// On desktop Chrome / indoor Wi-Fi, `enableHighAccuracy: true` often hangs
/// until timeout. Try high accuracy briefly first, then fall back to standard
/// network/cached location within the same timeout budget (never bypassing
/// permission denial).
Future<Position> readBrowserFix(Duration timeout) async {
  final highBudgetMs = (timeout.inMilliseconds * 0.45).round().clamp(
    1500,
    4000,
  );
  final fallbackBudgetMs = (timeout.inMilliseconds - highBudgetMs).clamp(
    1500,
    6000,
  );
  try {
    return await _requestBrowserPosition(
      enableHighAccuracy: true,
      maximumAgeMs: 15000,
      timeout: Duration(milliseconds: highBudgetMs),
    );
  } on PermissionDeniedException {
    rethrow;
  } on TimeoutException {
    return _requestBrowserPosition(
      enableHighAccuracy: false,
      maximumAgeMs: 120000,
      timeout: Duration(milliseconds: fallbackBudgetMs),
    );
  } on PositionUpdateException {
    return _requestBrowserPosition(
      enableHighAccuracy: false,
      maximumAgeMs: 120000,
      timeout: Duration(milliseconds: fallbackBudgetMs),
    );
  }
}

Future<Position> _requestBrowserPosition({
  required bool enableHighAccuracy,
  required int maximumAgeMs,
  required Duration timeout,
}) async {
  final result = Completer<Position>();
  web.window.navigator.geolocation.getCurrentPosition(
    ((web.GeolocationPosition fix) {
      if (result.isCompleted) return;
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
      if (result.isCompleted) return;
      result.completeError(switch (error.code) {
        1 => PermissionDeniedException(error.message),
        3 => TimeoutException(error.message),
        _ => PositionUpdateException(error.message),
      });
    }).toJS,
    web.PositionOptions(
      enableHighAccuracy: enableHighAccuracy,
      maximumAge: maximumAgeMs,
      timeout: timeout.inMilliseconds,
    ),
  );
  return result.future.timeout(timeout);
}
