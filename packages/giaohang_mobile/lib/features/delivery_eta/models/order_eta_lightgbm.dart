import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/ml/eta_simulation/coverage.dart';
import '../../../core/ml/eta_simulation/model.dart';
import '../../../core/models/order_model.dart';
import '../../../core/models/traffic_demo_clock.dart';
import 'order_eta.dart';

class _TravelForecast {
  const _TravelForecast(this.osrmMinutes, this.minutes, this.usedAi);

  final double osrmMinutes;
  final double minutes;
  final bool usedAi;

  Map<String, dynamic> into(Map original) => {
    ...Map<String, dynamic>.from(original),
    'travel_minutes': minutes,
    'baseline_minutes': osrmMinutes,
    'used_ai': usedAi,
    'travel_duration_source': usedAi ? 'route_duration_lightgbm_v1' : 'osrm',
  };
}

class EtaLightgbmModels {
  EtaLightgbmModels(this._travel, this._pickup);

  final EtaCorrectionModel _travel;
  final EtaCorrectionModel _pickup;
  static const _fallbackPickupMinutes = 5;

  static Future<EtaLightgbmModels> load() async {
    const travelAsset = 'assets/ml/eta_lightgbm_travel_demo.json';
    const pickupAsset = 'assets/ml/eta_lightgbm_pickup_demo.json';
    const package = 'packages/giaohang_mobile/';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final prefix = manifest.listAssets().contains('$package$travelAsset')
        ? package
        : '';
    final assets = await Future.wait([
      rootBundle.loadString('$prefix$travelAsset'),
      rootBundle.loadString('$prefix$pickupAsset'),
    ]);
    return EtaLightgbmModels(
      EtaCorrectionModel(jsonDecode(assets[0]) as Map<String, dynamic>),
      EtaCorrectionModel(jsonDecode(assets[1]) as Map<String, dynamic>),
    );
  }

  /// Local display data, separate from the snapshot used to enforce deadlines.
  OrderEta? predict(OrderModel order, OrderEta eta) {
    final snapshot = eta.data;
    if (snapshot == null ||
        order.driverId == null ||
        !eta.isFixed ||
        eta.usesDirectLightgbm ||
        snapshot['driver_id'] != order.driverId ||
        eta.number('preparation_minutes') != 0 ||
        eta.number('preparation_removed_minutes') != 0) {
      return null;
    }
    final assignedAt = DateTime.tryParse(
      snapshot['assigned_at']?.toString() ?? '',
    );
    if (assignedAt == null) return null;
    final origin =
        TrafficDemoClock.forecastAt(order.trafficDemoKey) ?? assignedAt;
    final approachLeg = snapshot['approach'];
    final deliveryLeg = snapshot['delivery'];
    if (approachLeg is! Map || deliveryLeg is! Map) return null;
    final approach = _predictLeg(approachLeg, origin);
    if (approach == null) return null;
    final expectedArrival = assignedAt.add(_duration(approach.minutes));
    final pickup = _predictPickup(order, expectedArrival);
    final timeToDeparture =
        approach.minutes + (pickup ?? _fallbackPickupMinutes);
    final delivery = _predictLeg(
      deliveryLeg,
      origin.add(_duration(timeToDeparture)),
    );
    if (delivery == null ||
        (!approach.usedAi && !delivery.usedAi && pickup == null)) {
      return null;
    }
    final handoff = eta.number('handoff_minutes');
    final total = timeToDeparture + delivery.minutes + handoff;
    final predictedAt = assignedAt.add(_duration(total)).toIso8601String();
    return OrderEta(
      data: {
        ...snapshot,
        'predicted_at': predictedAt,
        'initial_predicted_at': predictedAt,
        'initial_total_minutes': total,
        'remaining_minutes': total,
        'approach': approach.into(approachLeg),
        'pickup_minutes': pickup ?? _fallbackPickupMinutes,
        'pickup_duration_source': pickup == null
            ? 'default'
            : 'warehouse_pickup_lightgbm_v1',
        'pickup_model_version': pickup == null
            ? null
            : _pickup.metadata['version'],
        'pickup_sample_source': pickup == null ? null : 'synthetic',
        'delivery': delivery.into(deliveryLeg),
        'is_synthetic': true,
      },
      serverNow: eta.serverNow,
      observedAt: eta.observedAt,
      issue: eta.issue,
    );
  }

  _TravelForecast? _predictLeg(Map value, DateTime instant) {
    final meters = value['distance_meters'];
    final seconds = value['osrm_seconds'];
    if (meters is! num ||
        seconds is! num ||
        !meters.isFinite ||
        !seconds.isFinite ||
        meters < 0 ||
        seconds < 0) {
      return null;
    }
    if (meters == 0 && seconds == 0) return const _TravelForecast(0, 0, false);
    if (seconds == 0 ||
        meters / seconds * 3.6 < 1 ||
        meters / seconds * 3.6 > 90) {
      return null;
    }

    final baseline = seconds / 60;
    final fallback = _TravelForecast(baseline, baseline, false);
    final coordinates = value['route_points'];
    if (coordinates is! List ||
        coordinates.any(
          (point) =>
              point is! List || point.any((coordinate) => coordinate is! num),
        ) ||
        !EtaSimulationCoverage.containsRoute(
          coordinates.map(
            (point) => (point as List)
                .map((coordinate) => (coordinate as num).toDouble())
                .toList(),
          ),
        )) {
      return fallback;
    }
    final bounds = _travel.metadata['bounds'] as List;
    final distance = meters / 1000;
    if (!_within(baseline, bounds[0] as List) ||
        !_within(distance, bounds[1] as List)) {
      return fallback;
    }
    final local = _wallClock(instant);
    final minutes = _travel.predict([
      baseline,
      distance,
      (local.hour * 60 + local.minute).toDouble(),
      local.weekday >= DateTime.saturday ? 1 : 0,
    ]);
    return minutes > 0 ? _TravelForecast(baseline, minutes, true) : fallback;
  }

  int? _predictPickup(OrderModel order, DateTime instant) {
    final warehouses = _pickup.metadata['warehouses'] as List;
    for (final warehouse in warehouses.cast<Map>()) {
      if ((order.pickupLat - (warehouse['lat'] as num)).abs() > 0.000001 ||
          (order.pickupLng - (warehouse['lng'] as num)).abs() > 0.000001) {
        continue;
      }
      final local = _wallClock(instant);
      final raw = _pickup.predict([
        warehouse['key'] == 'warehouse_1' ? 1 : 0,
        warehouse['key'] == 'warehouse_2' ? 1 : 0,
        (local.hour * 60 + local.minute).toDouble(),
        for (var day = 1; day <= 7; day++) local.weekday == day ? 1 : 0,
      ]);
      if (raw <= 0 || raw > 60) return null;
      final rounded = raw.round();
      return rounded < 1 ? 1 : rounded;
    }
    return null;
  }

  static bool _within(double value, List bound) =>
      value >= (bound[0] as num) && value <= (bound[1] as num);

  static DateTime _wallClock(DateTime instant) =>
      instant.toUtc().add(const Duration(hours: 7));

  static Duration _duration(double minutes) =>
      Duration(milliseconds: (minutes * 60000).truncate());
}
