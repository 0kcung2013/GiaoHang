import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/driver/cancellation/driver_cancellation_providers.dart';
import 'package:giaohang_mobile/features/driver/cancellation/models/driver_acceptance_state.dart';
import 'package:giaohang_mobile/features/driver/monitoring/driver_monitoring_providers.dart';
import 'package:giaohang_mobile/features/driver/screens/home/driver_home_strings.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_data_body.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_home_layout.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_order_card_components.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_order_finance_panel.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_tab_bar.dart';
import 'package:giaohang_mobile/features/help_center/widgets/help_center_button.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('realtime offer never flashes on the dashboard at $size', (
      tester,
    ) async {
      final offers = StreamController<List<OrderModel>>.broadcast();
      addTearDown(offers.close);
      await _mount(tester, size: size, offers: offers.stream);
      offers.add([]);
      await tester.pumpAndSettle();
      expect(find.text(DriverHomeStrings.bannerOnlineSubtitle), findsOneWidget);
      expect(find.text(DriverHomeStrings.emptyActiveOrders), findsOneWidget);

      offers.add([_order('offer', offered: true)]);
      // Check individual frames: a fullscreen route opens after the first frame.
      for (var frame = 0; frame < 3; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.text('Có đơn mới đang chờ'), findsNothing);
        expect(find.text('GH-offer'), findsNothing);
        expect(find.text('Nhận đơn'), findsNothing);
        expect(
          find.text(DriverHomeStrings.bannerOnlineSubtitle),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('dashboard keeps accepted work when an offer arrives', (
    tester,
  ) async {
    await _mount(
      tester,
      size: const Size(1024, 768),
      offers: Stream.value([_order('offer', offered: true)]),
      assigned: [_order('active')],
    );
    await tester.pumpAndSettle();
    expect(find.text('GH-active'), findsOneWidget);
    expect(find.text('GH-offer'), findsNothing);
    expect(find.text('Nhận đơn'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.6),
    (const Size(390, 844), 1.0),
    (const Size(844, 390), 1.0),
  ]) {
    testWidgets('delivery action is reachable on the dashboard at $size', (
      tester,
    ) async {
      final order = _order('10482', status: 'delivering');
      await _mount(
        tester,
        size: size,
        textScale: scale,
        offers: const Stream.empty(),
        assigned: [order],
      );
      await tester.pumpAndSettle();

      if (const bool.fromEnvironment('CAPTURE_DRIVER_DASHBOARD') &&
          size.height > size.width) {
        await _capture(tester, 'driver_dashboard_active_${size.width.toInt()}');
      }

      expect(find.text(order.deliveryAddress), findsOneWidget);
      expect(find.text(order.pickupAddress), findsNothing);
      expect(find.text('67.510đ'), findsOneWidget);
      expect(find.text('15.300đ'), findsOneWidget);
      expect(find.text(DriverMonitoringStrings.active), findsOneWidget);
      expect(find.text(DriverHomeStrings.emptyActiveOrders), findsNothing);
      expect(find.byType(DriverOrderFinancePanel), findsNothing);
      expect(find.text('Tiếp tục giao hàng'), findsOneWidget);
      final continueButton = find.byType(DriverContinueDeliveryButton);
      expect(continueButton.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(continueButton).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(DriverTabBar)).top),
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

final _now = DateTime.utc(2026, 11, 7, 7);
final _monitoring = DriverMonitoring(
  assignmentId: 'assignment',
  driverId: 'driver',
  acceptedAt: _now.subtract(const Duration(minutes: 5)),
  departedAt: _now.subtract(const Duration(minutes: 4)),
  lastReceivedAt: _now,
);

OrderModel _order(
  String id, {
  bool offered = false,
  String status = 'assigned',
}) => OrderModel(
  id: id,
  customerId: 'customer',
  driverId: offered ? null : 'driver',
  status: offered ? 'confirmed' : status,
  offeredDriverId: offered ? 'driver' : null,
  offerExpiresAt: offered ? _now.add(const Duration(seconds: 45)) : null,
  pickupAddress: '12 Nguyễn Huệ, Quận 1',
  pickupLat: 10.77,
  pickupLng: 106.7,
  deliveryAddress: '85 Lê Lợi, Phường Bến Thành, TP. Hồ Chí Minh',
  deliveryLat: 10.78,
  deliveryLng: 106.71,
  createdAt: _now,
  updatedAt: _now,
  trackingCode: 'GH-$id',
  deliveryFee: 50000,
  receiverCollectionAmount: 67510,
  driverNetEarning: 15300,
  itemCategory: 'fragile',
  itemDescription: 'Vui lòng giữ thẳng khi vận chuyển.',
  driverMonitoring: status == 'delivering' ? _monitoring : null,
  serviceType: 'standard',
  paymentMethod: 'cash',
);

Future<void> _mount(
  WidgetTester tester, {
  required Size size,
  required Stream<List<OrderModel>> offers,
  List<OrderModel> assigned = const [],
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        driverByUserIdProvider.overrideWith(
          (ref, id) async => DriverModel(
            id: 'profile',
            userId: 'driver',
            isAvailable: true,
            updatedAt: _now,
            totalDeliveries: 0,
          ),
        ),
        availableOrdersProvider.overrideWith((ref, id) => offers),
        driverOrdersProvider.overrideWith((ref, id) => Stream.value(assigned)),
        driverAcceptanceStateProvider.overrideWith(
          (ref, id) => Stream.value(DriverAcceptanceState(serverNow: _now)),
        ),
        driverMonitoringProvider.overrideWith(
          (ref, id) => Stream.value(
            DriverMonitoringSnapshot.fromJson({
              'state': _monitoring.toJson(),
              'server_now': _now.toIso8601String(),
            }),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Consumer(
          builder: (context, ref, child) {
            ref.watch(availableOrdersProvider('driver'));
            return child!;
          },
          child: RepaintBoundary(
            key: const ValueKey('dashboard-capture'),
            child: Scaffold(
              backgroundColor: AppColors.bgLight,
              drawer: const Drawer(),
              appBar: AppBar(
                backgroundColor: AppColors.bgCard,
                title: Text('Tổng quan', style: AppTextStyles.headingMedium),
                actions: const [
                  HelpCenterButton(),
                  Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Icon(Icons.notifications_none_rounded),
                  ),
                ],
              ),
              bottomNavigationBar: DriverTabBar(
                currentIndex: 0,
                onSelected: (_) {},
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenH),
                child: DriverDashboardBody(
                  userId: 'driver',
                  layout: DriverHomeLayout.fromWidth(size.width),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _capture(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('dashboard-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final output = File('../../.tmp/$name.png');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
