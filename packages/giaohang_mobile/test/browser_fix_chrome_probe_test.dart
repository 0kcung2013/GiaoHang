@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/services/location_service.dart';
import 'package:web/web.dart' as web;

void main() {
  test(
    'manual retry reads the browser fix with console-equivalent settings',
    () async {
      final gps = web.window.navigator.geolocation;
      final original = gps.getProperty<JSFunction>('getCurrentPosition'.toJS);
      addTearDown(() => gps.setProperty('getCurrentPosition'.toJS, original));
      final captured = DateTime.now().millisecondsSinceEpoch;
      final result = {
        'timestamp': captured,
        'coords': {
          'latitude': 10.7769,
          'longitude': 106.7009,
          'accuracy': 150,
          'altitude': null,
          'altitudeAccuracy': null,
          'heading': null,
          'speed': null,
        },
      }.jsify();
      gps.setProperty(
        'getCurrentPosition'.toJS,
        ((JSFunction success, JSFunction error, web.PositionOptions options) {
          expect(options.timeout, 8000);
          expect(options.maximumAge, 0);
          expect(options.enableHighAccuracy, true);
          success.callAsFunction(null, result);
        }).toJS,
      );
      final service = LocationService();
      addTearDown(service.dispose);
      final fix = await service.getPositionForInspection();
      expect(fix?.latitude, 10.7769);
      expect(fix?.longitude, 106.7009);
      expect(fix?.accuracy, 150);
      expect(fix?.timestamp.millisecondsSinceEpoch, captured);
    },
  );
}
