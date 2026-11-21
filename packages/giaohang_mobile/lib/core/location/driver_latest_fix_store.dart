import 'dart:convert';

import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'driver_arrival_fix.dart';
import 'driver_location_producer_policy.dart';

/// One last driver capture for reload recovery, independent of order sessions.
class DriverLatestFixStore {
  static const _key = 'driver.latest_fix.v1';

  Future<DriverArrivalFix?> load(String driverUserId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(_key);
      if (stored == null) return null;
      final json = jsonDecode(stored) as Map<String, dynamic>;
      if (json['driverUserId'] != driverUserId) return null;

      return DriverArrivalFix(
        position: LatLng(
          (json['lat'] as num).toDouble(),
          (json['lng'] as num).toDouble(),
        ),
        capturedAt: DateTime.parse(json['capturedAt'] as String),
        accuracy: (json['accuracy'] as num).toDouble(),
        mode: DriverLocationMode.values.byName(json['mode'] as String),
        trafficDemoKey: json['trafficDemoKey'] as String?,
        simulated: json['simulated'] as bool,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String driverUserId, DriverArrivalFix fix) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _key,
        jsonEncode({
          'driverUserId': driverUserId,
          'lat': fix.position.latitude,
          'lng': fix.position.longitude,
          'capturedAt': fix.capturedAt.toUtc().toIso8601String(),
          'accuracy': fix.accuracy,
          'mode': fix.mode.name,
          'trafficDemoKey': fix.trafficDemoKey,
          'simulated': fix.simulated,
        }),
      );
    } catch (_) {
      // Storage may be unavailable. Live positioning still works.
    }
  }
}
