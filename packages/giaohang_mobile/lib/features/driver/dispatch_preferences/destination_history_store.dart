import 'dart:convert';

import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dispatch_preferences.dart';

class DestinationHistoryStore {
  static const _maxEntries = 10;

  Future<List<DispatchDestination>> load(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    return _decode(preferences.getString(_key(userId)));
  }

  Future<void> record(String userId, DispatchDestination destination) async {
    final preferences = await SharedPreferences.getInstance();
    final key = _key(userId);
    final history = _decode(preferences.getString(key));
    final updated = [
      destination,
      ...history.where((entry) => !_samePoint(entry.point, destination.point)),
    ];
    final saved = await preferences.setString(
      key,
      jsonEncode([
        for (final entry in updated.take(_maxEntries))
          {
            'latitude': entry.point.latitude,
            'longitude': entry.point.longitude,
            'label': entry.label,
          },
      ]),
    );
    if (!saved) throw StateError('Could not save destination history.');
  }

  static String _key(String userId) => 'driver.destination_history.v1.$userId';

  static bool _samePoint(LatLng a, LatLng b) =>
      (a.latitude - b.latitude).abs() <= 1e-9 &&
      (a.longitude - b.longitude).abs() <= 1e-9;

  static List<DispatchDestination> _decode(String? stored) {
    if (stored == null) return const [];
    try {
      final data = jsonDecode(stored);
      if (data is! List) return const [];
      return data.map(_decodeEntry).nonNulls.take(_maxEntries).toList();
    } on FormatException {
      return const [];
    }
  }

  static DispatchDestination? _decodeEntry(Object? entry) {
    if (entry case {
      'latitude': final num lat,
      'longitude': final num lng,
      'label': final String label,
    }) {
      if (lat >= -90 &&
          lat <= 90 &&
          lng >= -180 &&
          lng <= 180 &&
          label.trim().isNotEmpty) {
        return DispatchDestination(
          LatLng(lat.toDouble(), lng.toDouble()),
          label,
        );
      }
    }
    return null;
  }
}
