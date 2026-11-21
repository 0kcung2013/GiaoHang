import 'dart:io';
import 'dart:ui' as ui;

import 'package:giaohang_mobile/features/driver/screens/free_pick/widgets/free_pick_map_canvas.dart';
import 'package:giaohang_mobile/features/driver/screens/free_pick/utils/free_pick_radius.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';
import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);
  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets('radius circle follows controls and driver position at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var radius = 2000.0;
      LatLng? position = const LatLng(10.8, 106.7);
      late StateSetter update;
      final boundary = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: AppTextStyles.bodyMedium.fontFamily),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(size.width == 320 ? 1.6 : 1),
            ),
            child: child!,
          ),
          home: RepaintBoundary(
            key: boundary,
            child: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  update = setState;
                  return SizedBox.expand(
                    child: FreePickMapCanvas(
                      driverPosition: position,
                      orders: const [],
                      searchRadiusMeters: radius,
                      selectedOrderId: null,
                      onMapSettled: (_) {},
                      onOrderSelected: (_) {},
                      onLocate: () {},
                      onRadiusIncrease: () => setState(
                        () => radius = increaseFreePickRadius(radius),
                      ),
                      onRadiusDecrease: () => setState(
                        () => radius = decreaseFreePickRadius(radius),
                      ),
                      showBaseMap: false,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final circle = tester
          .widget<CircleLayer>(find.byType(CircleLayer))
          .circles
          .single;
      expect(circle.point, position);
      expect(circle.radius, 2000);
      expect(circle.useRadiusInMeter, isTrue);
      expect(circle.color, AppColors.info.withValues(alpha: 0.08));
      expect(find.text('Phạm vi tìm đơn ≤ 2 km'), findsOneWidget);
      expect(find.byTooltip('Về vị trí hiện tại'), findsOneWidget);
      expect(
        find.byKey(const Key('free-pick-radius-decrease')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('free-pick-radius-increase')),
        findsOneWidget,
      );
      if (size.width == 390) {
        await _capture(tester, boundary, 'free_pick_radius_2km_390');
      }
      await tester.tap(find.byKey(const Key('free-pick-radius-increase')));
      await tester.pumpAndSettle();
      final expanded = tester
          .widget<CircleLayer>(find.byType(CircleLayer))
          .circles
          .single;
      expect(expanded.radius, 2500);
      expect(expanded.point, position);
      expect(expanded.color, AppColors.accent.withValues(alpha: 0.08));
      if (size.width == 390) {
        await _capture(tester, boundary, 'free_pick_radius_2_5km_390');
      }
      await tester.tap(find.byKey(const Key('free-pick-radius-decrease')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CircleLayer>(find.byType(CircleLayer))
            .circles
            .single
            .radius,
        2000,
      );

      update(() => position = const LatLng(10.801, 106.701));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CircleLayer>(find.byType(CircleLayer))
            .circles
            .single
            .point,
        position,
      );
      update(() => position = null);
      await tester.pumpAndSettle();
      expect(find.byType(CircleLayer), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('disables plus at the maximum 3 km road limit', (tester) async {
    var increaseCount = 0;
    var decreaseCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 375,
          height: 700,
          child: FreePickMapCanvas(
            driverPosition: const LatLng(10.8, 106.7),
            orders: const [],
            searchRadiusMeters: 3000,
            selectedOrderId: null,
            onMapSettled: (_) {},
            onOrderSelected: (_) {},
            onLocate: () {},
            onRadiusIncrease: () => increaseCount++,
            onRadiusDecrease: () => decreaseCount++,
            showBaseMap: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<CircleLayer>(find.byType(CircleLayer))
          .circles
          .single
          .radius,
      3000,
    );
    expect(find.text('FreePick ≤ 3 km đường đi'), findsOneWidget);

    await tester.tap(find.byKey(const Key('free-pick-radius-increase')));
    await tester.tap(find.byKey(const Key('free-pick-radius-decrease')));
    expect(increaseCount, 0);
    expect(decreaseCount, 1);
  });

  testWidgets('uses exactly two colors for selected and remaining orders', (
    tester,
  ) async {
    final orders = [_order('one', 10.81), _order('two', 10.82)];

    Future<void> pump(String selectedId) {
      return tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 375,
            height: 700,
            child: FreePickMapCanvas(
              driverPosition: const LatLng(10.78, 106.68),
              orders: orders,
              searchRadiusMeters: 2500,
              selectedOrderId: selectedId,
              onMapSettled: (_) {},
              onOrderSelected: (_) {},
              onLocate: () {},
              onRadiusIncrease: () {},
              onRadiusDecrease: () {},
              showBaseMap: false,
            ),
          ),
        ),
      );
    }

    await pump('one');
    await tester.pumpAndSettle();
    expect(_markerColor(tester, 'one'), AppColors.accent);
    expect(_markerColor(tester, 'two'), AppColors.markerPickup);

    await pump('two');
    await tester.pumpAndSettle();
    expect(_markerColor(tester, 'one'), AppColors.markerPickup);
    expect(_markerColor(tester, 'two'), AppColors.accent);
  });

  testWidgets(
    'shows searchable FreePick orders inside and outside the 2 km circle',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 375,
            height: 700,
            child: FreePickMapCanvas(
              driverPosition: const LatLng(10.78, 106.68),
              orders: [_order('near', 10.79), _order('far', 10.81)],
              searchRadiusMeters: 3000,
              selectedOrderId: 'far',
              onMapSettled: (_) {},
              onOrderSelected: (_) {},
              onLocate: () {},
              onRadiusIncrease: () {},
              onRadiusDecrease: () {},
              showBaseMap: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('free-pick-order-marker-near')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('free-pick-order-marker-far')),
        findsOneWidget,
      );
    },
  );
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_FREE_PICK_RADIUS')) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final capture = await boundary.toImage();
    final bytes = await capture.toByteData(format: ui.ImageByteFormat.png);
    capture.dispose();
    final file = File('../../artifacts/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Color? _markerColor(WidgetTester tester, String id) {
  final marker = find.byKey(ValueKey('free-pick-order-marker-$id'));
  final container = tester.widget<Container>(
    find.descendant(of: marker, matching: find.byType(Container)).first,
  );
  return (container.decoration as BoxDecoration?)?.color;
}

OrderModel _order(String id, double latitude) {
  final now = DateTime(2099);
  return OrderModel(
    id: id,
    customerId: 'customer',
    status: 'confirmed',
    pickupAddress: 'Điểm lấy $id',
    pickupLat: latitude,
    pickupLng: 106.68,
    deliveryAddress: 'Điểm giao $id',
    deliveryLat: latitude + 0.01,
    deliveryLng: 106.69,
    createdAt: now,
    trackingCode: 'GH-DEMO-$id',
    deliveryFee: 18000,
    serviceType: 'standard',
    paymentMethod: 'cash',
    codCollectionAmount: 50000,
    driverNetEarning: 18000,
    driverAdvanceAmount: 50000,
    receiverCollectionAmount: 68000,
    assignmentExpiresAt: now,
    updatedAt: now,
  );
}
