import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/ml/eta_simulation/model.dart';
import 'package:giaohang_mobile/core/ml/eta_simulation/profile.dart';
import 'package:giaohang_mobile/core/models/delivery_eta_route_profile.dart';
import 'package:giaohang_mobile/core/utils/delivery_eta_calculator.dart';
import 'package:giaohang_mobile/core/utils/delivery_traffic_route_analyzer.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/models/traffic_demo_scenario.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/widgets/traffic_demo_route_selector.dart';
import 'package:latlong2/latlong.dart';

Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  const peak = TrafficDemoScenario.hcmHistoricCongestion;
  const offPeak = TrafficDemoScenario.hcmHistoricClearTraffic;
  final fixture = readJson('test/fixtures/traffic_demo_eta_route.json');
  final route = fixture['route'] as Map<String, dynamic>;

  test('both demo hours use the order pins and keep OSRM snaps separate', () {
    final pickup = fixture['pickup'];
    final delivery = fixture['delivery'];
    for (final scenario in [peak, offPeak]) {
      expect(scenario.pickup, LatLng(pickup['lat'], pickup['lng']));
      expect(scenario.delivery, LatLng(delivery['lat'], delivery['lng']));
      expect(scenario.pickupAddress, 'Điểm lấy mẫu · TP.HCM');
      expect(scenario.deliveryAddress, 'Điểm giao mẫu · TP.HCM');
    }
    expect(peak.forecastAt, isNot(offPeak.forecastAt));

    for (final waypoint in fixture['waypoints']) {
      expect(waypoint['distance'], inExclusiveRange(0, 100));
    }
    expect(route['distance_meters'], inInclusiveRange(950, 1050));
    expect(route['points'].first, fixture['waypoints'][0]['location']);
    expect(route['points'].last, fixture['waypoints'][1]['location']);
  });

  test('LightGBM changes speed colors and travel time for the same route', () {
    final model = EtaCorrectionModel(
      readJson('assets/ml/eta_simulation_model.json'),
    );
    final context = readJson('assets/ml/eta_simulation_context.json');
    final travelMinutes = <double>[];
    final colorMeters = <Map<DeliveryTrafficLevel, double>>[];

    for (final scenario in [peak, offPeak]) {
      final forecast = buildEtaProfile(
        route,
        scenario.forecastAt.toIso8601String(),
        model,
        context,
      );
      final profile = DeliveryEtaRouteProfile.fromJson(forecast)!;
      expect(profile.usesAi, isTrue);
      expect(profile.isSynthetic, isTrue);
      expect(forecast['ai_coverage_ratio'], 1);

      final eta = DeliveryEtaCalculator.calculate(
        distanceMeters: profile.distanceMeters,
        routeDurationSeconds: (route['osrm_seconds'] as num).toDouble(),
        quotedAt: scenario.forecastAt,
        routePoints: profile.points,
        speedProfile: profile,
      );
      expect(eta.usedAiCorrection, isTrue);
      expect(
        eta.calibratedTravelMinutes,
        closeTo(forecast['travel_minutes'], 1e-8),
      );
      travelMinutes.add(eta.calibratedTravelMinutes);

      final meters = <DeliveryTrafficLevel, double>{};
      for (final segment in profile.trafficSegments) {
        expect(segment.usesSpeedColors, isTrue);
        meters.update(
          segment.level,
          (sum) => sum + segment.distanceMeters,
          ifAbsent: () => segment.distanceMeters,
        );
      }
      expect(meters, isNot(contains(DeliveryTrafficLevel.unavailable)));
      colorMeters.add(meters);
    }

    // v3 effective speed: signal waits grow at peak (about 1.1 minutes here).
    expect(travelMinutes[0] - travelMinutes[1], inInclusiveRange(0.9, 1.3));
    expect(colorMeters[0][DeliveryTrafficLevel.congested], greaterThan(0));
    // Off-peak still slows at stops and leg ends, but over a shorter distance.
    expect(
      colorMeters[1][DeliveryTrafficLevel.congested]!,
      lessThan(colorMeters[0][DeliveryTrafficLevel.congested]!),
    );
    expect(
      colorMeters[1][DeliveryTrafficLevel.clear],
      greaterThan(colorMeters[0][DeliveryTrafficLevel.clear]!),
    );
  });

  testWidgets('the sample route and both hours fit at large text sizes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var sampleSelected = false;
    TrafficDemoScenario? selectedScenario;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: TrafficDemoRouteSelector(
                selectedId: peak.id,
                onUseSampleRoute: () => sampleSelected = true,
                onApply: (scenario) => selectedScenario = scenario,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Kho hàng 1 · 3 phút'), findsOneWidget);
    expect(find.text('Kho hàng 2 · 10 phút'), findsOneWidget);
    await tester.tap(find.text('Tuyến mẫu ETA'));
    await tester.tap(
      find.byKey(
        ValueKey('traffic-demo-route-${TrafficDemoScenario.warehouse2.id}'),
      ),
    );
    expect(sampleSelected, isTrue);
    expect(selectedScenario, TrafficDemoScenario.warehouse2);
    expect(tester.takeException(), isNull);
  });
}
