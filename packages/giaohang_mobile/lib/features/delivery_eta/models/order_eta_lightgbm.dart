import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../../../core/ml/eta_simulation/model.dart';
import '../../../core/models/order_model.dart';

/// Offline pickup parity checks only. Displayed ETA always comes from the server.
class EtaLightgbmModels {
  EtaLightgbmModels(this._pickup);
  final EtaCorrectionModel _pickup;

  static Future<EtaLightgbmModels> load() async {
    const asset = 'assets/ml/eta_lightgbm_pickup_demo.json';
    const package = 'packages/giaohang_mobile/';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final path = manifest.listAssets().contains('$package$asset')
        ? '$package$asset'
        : asset;
    final data = await rootBundle.loadString(path);
    return EtaLightgbmModels(
      EtaCorrectionModel(jsonDecode(data) as Map<String, dynamic>),
    );
  }

  int? predictPickup(OrderModel order, DateTime instant) {
    final locations = _pickup.metadata['locations'];
    if (locations is! Map) return null;
    final key = _pickupLocationKey(order.pickupLat, order.pickupLng);
    if (key == null) return null;
    final profile = locations[key];
    if (profile is! Map) return null;

    final local = _wallClock(instant);
    final dayOfWeek = local.weekday - 1; // 0=Mon .. 6=Sun
    final isWeekend = dayOfWeek >= 5 ? 1.0 : 0.0;
    final peakHours =
        (_pickup.metadata['peak_hours'] as List?)
            ?.map((h) => (h as num).toInt())
            .toSet() ??
        const {7, 8, 17, 18};
    final isPeak = peakHours.contains(local.hour) ? 1.0 : 0.0;
    final slotMean = isPeak == 1.0
        ? (profile['peak_mean_minutes'] as num).toDouble()
        : (profile['off_peak_mean_minutes'] as num).toDouble();

    final raw = _pickup.predict([
      (local.hour * 60 + local.minute).toDouble(),
      dayOfWeek.toDouble(),
      isWeekend,
      isPeak,
      (profile['mean_minutes'] as num).toDouble(),
      (profile['median_minutes'] as num).toDouble(),
      (profile['std_minutes'] as num).toDouble(),
      slotMean,
      math.log(1 + (profile['sample_count'] as num).toDouble()),
    ]);
    if (!raw.isFinite || raw <= 0 || raw > 60) return null;
    final rounded = (raw + 0.5).floor();
    return rounded < 1 ? 1 : (rounded > 60 ? 60 : rounded);
  }

  static String? _pickupLocationKey(double lat, double lng) {
    if (!lat.isFinite || !lng.isFinite) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    if ((lat - 10.8909426410856).abs() <= 0.000001 &&
        (lng - 106.701318121305).abs() <= 0.000001) {
      return 'warehouse_1';
    }
    if ((lat - 10.89104).abs() <= 0.000001 &&
        (lng - 106.70141).abs() <= 0.000001) {
      return 'warehouse_2';
    }
    String round4(double value) {
      final sign = value < 0 ? -1 : 1;
      final scaled = (value.abs() * 10000 + 0.5 + 1e-12).floor();
      final rounded = (sign * scaled) / 10000;
      return (rounded == 0 ? 0.0 : rounded).toStringAsFixed(4);
    }

    return 'loc:${round4(lat)},${round4(lng)}';
  }

  static DateTime _wallClock(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 7));
}
