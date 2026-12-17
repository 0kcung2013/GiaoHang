import 'dart:math' as math;

/// An ETA snapshot for display. The operational deadline stays in OrderModel.
class OrderEta {
  static const fixedCalculationMode = 'assignment_once_v1';
  static const deliveryArrivalTarget = 'delivery_arrival';
  OrderEta({
    required this.data,
    required this.serverNow,
    required this.observedAt,
    this.issue,
    this.deliveryArrivedAt,
  });

  final Map<String, dynamic>? data;
  final DateTime serverNow;
  final DateTime observedAt;
  final String? issue;
  final DateTime? deliveryArrivedAt;
  String? get phase => data?['phase'] as String?;
  bool get isDeliveryArrival =>
      data?['eta_target'] == deliveryArrivalTarget;
  bool get hasArrivedAtDelivery => deliveryArrivedAt != null;
  int get handoffMinutes => (data?['handoff_minutes'] as num?)?.round() ?? 5;
  DateTime? get predictedAt =>
      DateTime.tryParse(data?['predicted_at']?.toString() ?? '');
  DateTime? get computedAt =>
      DateTime.tryParse(data?['computed_at']?.toString() ?? '');
  // Fixed snapshots store the adjusted whole trip in remaining_minutes.
  int? get plannedMinutes {
    final total = data?['remaining_minutes'];
    if (total is num && total.isFinite && total > 0) return total.ceil();
    final assigned = DateTime.tryParse(data?['assigned_at']?.toString() ?? '');
    final arrival = predictedAt;
    if (assigned == null || arrival == null || !arrival.isAfter(assigned)) {
      return null;
    }
    return (arrival.difference(assigned).inMilliseconds /
            Duration.millisecondsPerMinute)
        .ceil();
  }

  bool get hasEstimate => computedAt != null;
  bool get isFixed => data?['calculation_mode'] == fixedCalculationMode;
  bool get isSynthetic => data?['is_synthetic'] == true;
  double number(String name) => (data?[name] as num?)?.toDouble() ?? 0;
  bool get usesAi =>
      data?['approach']?['used_ai'] == true ||
      data?['delivery']?['used_ai'] == true;
  String? get pickupDurationSource =>
      data?['pickup_duration_source'] as String?;
  String? get pickupModelVersion => data?['pickup_model_version'] as String?;
  String? get pickupFallbackReason =>
      data?['pickup_fallback_reason'] as String?;
  bool get usesLightgbmPickup =>
      pickupDurationSource == 'warehouse_pickup_lightgbm_v1';
  bool get hasLightgbmDetails =>
      data?['approach']?['travel_duration_source'] == 'segment_speed_lightgbm_v1' ||
      data?['delivery']?['travel_duration_source'] == 'segment_speed_lightgbm_v1' ||
      usesLightgbmPickup ||
      data?['approach']?['travel_duration_source'] ==
          'route_duration_lightgbm_v1' ||
      data?['delivery']?['travel_duration_source'] ==
          'route_duration_lightgbm_v1';

  (double, double)? get _travelTotals {
    var meters = 0.0, minutes = 0.0;
    for (final name in ['approach', 'delivery']) {
      final leg = data?[name];
      if (leg is! Map) return null;
      final distance = leg['distance_meters'], time = leg['travel_minutes'];
      if (distance is! num ||
          time is! num ||
          !distance.isFinite ||
          !time.isFinite ||
          distance < 0 ||
          time < 0 ||
          (distance > 0 && time == 0)) {
        return null;
      }
      meters += distance;
      minutes += time;
    }
    return meters > 0 && minutes > 0 ? (meters, minutes) : null;
  }

  double? get distanceMeters => _travelTotals?.$1;
  double? get averageSpeedKmh {
    final totals = _travelTotals;
    return totals == null ? null : totals.$1 * .06 / totals.$2;
  }

  double? get lightgbmComparisonMinutes {
    final approach = data?['approach']?['lightgbm_travel_minutes'];
    final delivery = data?['delivery']?['lightgbm_travel_minutes'];
    if (approach is! num ||
        delivery is! num ||
        !approach.isFinite ||
        !delivery.isFinite) {
      return null;
    }
    return (approach + delivery).toDouble();
  }

  DateTime serverTimeAt(DateTime clock) =>
      serverNow.add(clock.difference(observedAt));
  bool staleAt(DateTime clock) =>
      issue != null ||
      (!isFixed &&
          computedAt != null &&
          serverTimeAt(clock).difference(computedAt!) >
              const Duration(minutes: 2));
  int remainingAt(DateTime clock) => predictedAt == null
      ? 0
      : math
            .max(0, predictedAt!.difference(serverTimeAt(clock)).inSeconds / 60)
            .ceil();

  factory OrderEta.fromJson(Map<String, dynamic> json, {DateTime? observedAt}) {
    final now = observedAt ?? DateTime.now();
    return OrderEta(
      data: json['eta'] is Map
          ? Map<String, dynamic>.from(json['eta'] as Map)
          : null,
      serverNow: DateTime.tryParse(json['server_now']?.toString() ?? '') ?? now,
      observedAt: now,
      issue: json['issue'] as String?,
      deliveryArrivedAt: DateTime.tryParse(
        json['delivery_arrived_at']?.toString() ?? '',
      ),
    );
  }
}
