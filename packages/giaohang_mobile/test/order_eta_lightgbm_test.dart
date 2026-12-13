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

  final eta = OrderEta(
    data: {
      'calculation_mode': OrderEta.fixedCalculationMode,
      'driver_id': 'driver',
      'assigned_at': assigned.toIso8601String(),
      'computed_at': assigned.toIso8601String(),
      'predicted_at': assigned
          .add(const Duration(minutes: 40))
          .toIso8601String(),
      'handoff_minutes': 5,
      'approach': leg('driver_to_pickup'),
      'delivery': leg('cmt8_pham_van_dong'),
    },
    serverNow: assigned,
    observedAt: assigned,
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
        .add(const Duration(minutes: 65))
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
    'two official OSRM legs and bundled models produce three demo forecasts',
    () {
      final first = models.predict(order(), eta)!;
      final second = models.predict(order(warehouseTwo: true), eta)!;
      expect(first.usesDirectLightgbm, isTrue);
      expect(first.data!['approach']['used_ai'], isTrue);
      expect(first.data!['delivery']['used_ai'], isTrue);
      expect(
        first.data!['pickup_duration_source'],
        'warehouse_pickup_lightgbm_v1',
      );
      expect(
        [first.number('pickup_minutes'), second.number('pickup_minutes')],
        [3, 10],
      );
      expect(
        first.data!['approach']['baseline_minutes'],
        closeTo(104.7 / 60, 1e-9),
      );
      expect(
        first.data!['delivery']['baseline_minutes'],
        closeTo(1081.9 / 60, 1e-9),
      );
      expect(first.number('handoff_minutes'), 5);
      expect(eta.predictedAt, assigned.add(const Duration(minutes: 40)));
    },
  );

  test(
    'ordinary orders use LightGBM for covered routes and five minutes at unknown pickup points',
    () {
      final candidate = order(demo: false, knownPickup: false);
      final display = models.predict(candidate, eta)!;
      expect(display.usesDirectLightgbm, isTrue);
      expect(display.number('pickup_minutes'), 5);
      expect(display.data!['pickup_duration_source'], 'default');

      final outside = OrderEta(
        data: {
          ...eta.data!,
          for (final legName in ['approach', 'delivery'])
            legName: {
              ...(eta.data![legName] as Map),
              'route_points': [
                [107, 11],
                [107.01, 11.01],
              ],
            },
        },
        serverNow: eta.serverNow,
        observedAt: eta.observedAt,
      );
      expect(models.predict(candidate, outside), isNull);
      expect(
        models.predict(candidate.copyWith(driverId: 'new-driver'), eta),
        isNull,
      );
      expect(models.predict(candidate, display), isNull);
    },
  );

  testWidgets(
    'the default development app shows the model in the main ETA panel',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final demoOrder = order().copyWith(
        estimatedDeliveryAt: assigned.add(const Duration(minutes: 45)),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderEtaProvider(
              demoOrder.id,
            ).overrideWith((ref) => Stream.value(eta)),
            etaLightgbmModelsProvider.overrideWith((ref) => models),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OrderEtaPanel(
                  order: demoOrder,
                  showDetails: false,
                  showTotal: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(OrderEtaStrings.completion), findsOneWidget);
      expect(find.text('12:40'), findsNothing);
      expect(find.text('Hạn hoàn thành · 12:45'), findsOneWidget);
      await tester.tap(find.text(OrderEtaStrings.details));
      await tester.pumpAndSettle();
      expect(find.textContaining('dữ liệu mô phỏng'), findsNothing);
      expect(find.byTooltip(OrderEtaStrings.lightgbmSource), findsOneWidget);
      expect(find.text('3 phút'), findsOneWidget);
      expect(find.textContaining('OSRM'), findsNothing);
      expect(
        find.byTooltip(OrderEtaStrings.lightgbmWithOsrm(1.75)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
