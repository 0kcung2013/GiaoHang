import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/delivery_eta/models/order_eta.dart';
import 'package:giaohang_mobile/features/delivery_eta/models/order_eta_lightgbm.dart';
import 'package:giaohang_mobile/features/delivery_eta/order_eta_providers.dart';
import 'package:giaohang_mobile/features/delivery_eta/order_eta_strings.dart';
import 'package:giaohang_mobile/features/delivery_eta/widgets/order_eta_panel.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final assigned = DateTime.utc(2026, 12, 4, 5);
  final routes =
      jsonDecode(File('test/fixtures/utraffic_routes.json').readAsStringSync())
          as Map<String, dynamic>;
  late EtaLightgbmModels models;

  Map<String, dynamic> leg(String key) {
    final route = routes[key] as Map;
    return {
      'distance_meters': route['distance'],
      'osrm_seconds': route['duration'],
      'route_points': route['geometry']['coordinates'],
      'travel_minutes': (route['duration'] as num) / 60,
    };
  }

  OrderEta serverEta({
    int pickupMinutes = 3,
    String pickupSource = 'warehouse_pickup_lightgbm_v1',
    String? pickupVersion = 'pickup_lgbm_unified_v1',
    String? fallbackReason,
    bool arrivalTarget = true,
    double totalMinutes = 15,
    DateTime? serverNow,
    DateTime? deliveryArrivedAt,
  }) => OrderEta(
    data: {
      'version': arrivalTarget ? 11 : 10,
      if (arrivalTarget) 'eta_target': OrderEta.deliveryArrivalTarget,
      'calculation_mode': OrderEta.fixedCalculationMode,
      'driver_id': 'driver',
      'assigned_at': assigned.toIso8601String(),
      'computed_at': assigned.toIso8601String(),
      'predicted_at': assigned
          .add(Duration(milliseconds: (totalMinutes * 60000).round()))
          .toIso8601String(),
      'initial_predicted_at': assigned
          .add(Duration(milliseconds: (totalMinutes * 60000).round()))
          .toIso8601String(),
      'initial_total_minutes': totalMinutes,
      'remaining_minutes': totalMinutes,
      'preparation_minutes': 0,
      'preparation_removed_minutes': 0,
      'pickup_minutes': pickupMinutes,
      'pickup_duration_source': pickupSource,
      'pickup_model_version': pickupVersion,
      'pickup_fallback_reason': fallbackReason,
      'handoff_minutes': 5,
      'approach': leg('driver_to_pickup'),
      'delivery': leg('cmt8_pham_van_dong'),
    },
    serverNow: serverNow ?? assigned,
    observedAt: DateTime.now(),
    deliveryArrivedAt: deliveryArrivedAt,
  );

  OrderModel order({
    bool warehouseTwo = false,
    bool demo = true,
    bool knownPickup = true,
  }) => OrderModel.fromJson({
    'id': 'fixture-order',
    'driver_id': 'driver',
    'status': 'assigned',
    'traffic_demo_key': demo ? 'off_peak' : null,
    'pickup_lat': !knownPickup
        ? 10.8
        : warehouseTwo
        ? 10.89104
        : 10.8909426410856,
    'pickup_lng': warehouseTwo ? 106.70141 : 106.701318121305,
    'estimated_delivery_at': assigned
        .add(const Duration(minutes: 52))
        .toIso8601String(),
  });

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    models = await EtaLightgbmModels.load();
  });

  test(
    'travel times use the original duration rounded to the nearest second',
    () {
      expect(OrderEtaStrings.travelDuration(0), '0 giây');
      expect(OrderEtaStrings.travelDuration(0.6), '36 giây');
      expect(OrderEtaStrings.travelDuration(0.556), '33 giây');
      expect(OrderEtaStrings.travelDuration(0.999), '1 phút');
      expect(OrderEtaStrings.travelDuration(1.6), '1 phút 36 giây');
      expect(OrderEtaStrings.travelDuration(2), '2 phút');
      expect(OrderEtaStrings.lightgbmWithOsrm(0.6), contains('OSRM: 36 giây'));
    },
  );

  test(
    'bundled unified LightGBM schema v2 predicts Kho 1 = 3m, Kho 2 = 10m, and unknown returns null for fallback',
    () {
      expect(models.predictPickup(order(), assigned), 3);
      expect(models.predictPickup(order(warehouseTwo: true), assigned), 10);
      expect(models.predictPickup(order(knownPickup: false), assigned), isNull);
    },
  );

  test(
    'server travel metadata supports new segments and legacy direct snapshots',
    () {
      for (final source in [
        'segment_speed_lightgbm_v1',
        'route_duration_lightgbm_v1',
      ]) {
        final eta = serverEta(pickupSource: 'default_5m', pickupVersion: null);
        eta.data!['approach']['travel_duration_source'] = source;
        expect(eta.hasLightgbmDetails, isTrue);
        expect(eta.usesLightgbmPickup, isFalse);
      }
    },
  );

  test(
    'orderEtaDisplayProvider returns exact server ETA without debug-mode local override',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final backendSnapshot = serverEta(
        pickupMinutes: 5,
        pickupSource: 'default_5m',
        pickupVersion: 'pickup_lgbm_unified_v1',
        fallbackReason: 'location_new',
      );
      final displayed = container.read(
        orderEtaDisplayProvider((order: order(), eta: backendSnapshot)),
      );
      expect(identical(displayed, backendSnapshot), isTrue);
      expect(displayed.predictedAt, backendSnapshot.predictedAt);
      expect(displayed.number('pickup_minutes'), 5);
      expect(displayed.pickupDurationSource, 'default_5m');
    },
  );

  testWidgets(
    'OrderEtaPanel renders arrival ETA (3 components), completion deadline, and handoff note',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Assigned 12:00 VN (05:00 UTC), arrival ETA 12:15 VN (T=15m), deadline 12:26 VN (15+5+6=26m).
      final backend = serverEta(
        pickupMinutes: 3,
        pickupSource: 'warehouse_pickup_lightgbm_v1',
        pickupVersion: 'pickup_lgbm_unified_v1',
        totalMinutes: 15,
      );
      final demoOrder = order().copyWith(
        estimatedDeliveryAt: assigned.add(const Duration(minutes: 26)),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderEtaProvider(
              demoOrder.id,
            ).overrideWith((ref) => Stream.value(backend)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OrderEtaPanel(
                  order: demoOrder,
                  showDetails: true,
                  showTotal: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(OrderEtaStrings.predictedArrival), findsOneWidget);
      expect(find.text('12:15'), findsOneWidget);
      expect(find.text('Tổng đến điểm giao · 15 phút'), findsOneWidget);
      expect(find.text('Hạn hoàn thành đơn · 12:26'), findsOneWidget);
      await tester.tap(find.text(OrderEtaStrings.details));
      await tester.pumpAndSettle();
      expect(find.byTooltip(OrderEtaStrings.lightgbmSource), findsOneWidget);
      expect(find.text('3 phút'), findsOneWidget);
      // Handoff is NOT listed inside the 3-part arrival ETA breakdown; explained in deadline note.
      expect(find.text(OrderEtaStrings.deliveryHandling), findsNothing);
      expect(
        find.text(OrderEtaStrings.handoffInDeadlineNote(5)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'arriving at dropoff stops countdown with Đang chờ bàn giao, and passing ETA before deadline does not report violation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deliveringOrder = order().copyWith(
        status: 'delivering',
        estimatedDeliveryAt: assigned.add(const Duration(minutes: 26)),
      );

      // Case 1: Past ETA (12:18 VN) but before completion deadline (12:26 VN), not yet arrived
      final pastEtaNotLate = serverEta(
        totalMinutes: 15,
        serverNow: assigned.add(const Duration(minutes: 18)),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderEtaProvider(
              deliveringOrder.id,
            ).overrideWith((ref) => Stream.value(pastEtaNotLate)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: OrderEtaPanel(
                order: deliveringOrder,
                showDetails: false,
                showTotal: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(OrderEtaStrings.pastArrivalEta), findsOneWidget);
      expect(find.text(OrderEtaStrings.pastDeadline), findsNothing);

      // Case 2: Arrived at dropoff at ETA (12:15 VN), now 12:20 VN (before deadline 12:26 VN)
      final arrivedWaiting = serverEta(
        totalMinutes: 15,
        serverNow: assigned.add(const Duration(minutes: 20)),
        deliveryArrivedAt: assigned.add(const Duration(minutes: 15)),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderEtaProvider(
              deliveringOrder.id,
            ).overrideWith((ref) => Stream.value(arrivedWaiting)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: OrderEtaPanel(
                order: deliveringOrder,
                showDetails: false,
                showTotal: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(OrderEtaStrings.waitingHandoff), findsOneWidget);
      expect(find.text(OrderEtaStrings.pastDeadline), findsNothing);
      expect(find.text(OrderEtaStrings.pastArrivalEta), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'OrderEtaPanel displays default 5m source tooltip without handoff in v11 ETA breakdown',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final backend = serverEta(
        pickupMinutes: 5,
        pickupSource: 'default_5m',
        pickupVersion: 'pickup_lgbm_unified_v1',
        fallbackReason: 'location_new',
        totalMinutes: 20,
      );
      final newOrder = order(demo: false, knownPickup: false);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderEtaProvider(
              newOrder.id,
            ).overrideWith((ref) => Stream.value(backend)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OrderEtaPanel(
                  order: newOrder,
                  showDetails: true,
                  showTotal: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(OrderEtaStrings.details));
      await tester.pumpAndSettle();
      expect(find.byTooltip(OrderEtaStrings.defaultSource), findsOneWidget);
      // Only 1 "5 phút" row (pickup); handoff is excluded from v11 arrival ETA steps.
      expect(find.text('5 phút'), findsOneWidget);
      expect(find.text(OrderEtaStrings.deliveryHandling), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
