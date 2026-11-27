import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/models/order_route_distance.dart';
import 'package:giaohang_mobile/core/models/driver_wallet.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/providers/driver_wallet_providers.dart';
import 'package:giaohang_mobile/features/driver/cancellation/driver_cancellation_providers.dart';
import 'package:giaohang_mobile/features/driver/cancellation/models/driver_acceptance_state.dart';
import 'package:giaohang_mobile/features/driver/screens/account/widgets/driver_account_header_title.dart';
import 'package:giaohang_mobile/features/driver/screens/home/providers/driver_order_route_distance_provider.dart';
import 'package:giaohang_mobile/features/driver/screens/orders/widgets/driver_orders_body.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_stitch_style.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.6),
    (const Size(844, 390), 1.6),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets(
      'orders keep real income and reachable actions at $size x$scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final now = DateTime.now().toUtc();
        final key = GlobalKey();
        await tester.pumpWidget(
          _app(
            now: now,
            size: size,
            scale: scale,
            captureKey: key,
            active: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Đơn mới'), findsNothing);
        expect(find.text('Đang xử lý đơn'), findsOneWidget);
        expect(find.text('250.000đ'), findsOneWidget);
        expect(find.text('40.000đ'), findsOneWidget);
        expect(find.text('Gọi trước khi giao.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (size.width == 390) {
          await _capture(tester, key, 'flutter_dang_chay.png');
        }
        await tester.ensureVisible(find.text('Tiếp tục giao hàng'));
        await tester.pumpAndSettle();
        expect(find.text('Tiếp tục giao hàng').hitTestable(), findsOneWidget);
        // Đã giữ hàng: tiếp tục bảo vệ quy tắc không cho hủy ở giai đoạn giao.
        expect(find.text('Hủy đơn'), findsNothing);

        await tester.tap(find.text('Hoàn tất'));
        await tester.pumpAndSettle();
        expect(find.textContaining('4 ngày gần đây'), findsOneWidget);
        expect(find.text('35.000đ'), findsOneWidget);
        expect(find.text('GH-old'), findsNothing);
        expect(tester.takeException(), isNull);
        if (size.width == 390) {
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await _capture(tester, key, 'flutter_hoan_tat.png');
        }
        await tester.tap(find.text('Đang chạy'));
        await tester.pumpAndSettle();
        expect(find.text('250.000đ'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          _app(
            now: now,
            size: size,
            scale: scale,
            captureKey: key,
            active: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đơn mới'), findsWidgets);
        expect(find.text('42.000đ'), findsOneWidget);
        expect(find.text('250.000đ'), findsNothing);
        if (size.width == 390) {
          await _capture(tester, key, 'flutter_don_moi.png');
        }
        await tester.ensureVisible(find.text('Nhận đơn'));
        await tester.pumpAndSettle();
        expect(find.text('Nhận đơn').hitTestable(), findsOneWidget);
        await tester.ensureVisible(find.text('Chuyển đơn'));
        await tester.pumpAndSettle();
        expect(find.text('Chuyển đơn').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

Widget _app({
  required DateTime now,
  required Size size,
  required double scale,
  required GlobalKey captureKey,
  required bool active,
}) => ProviderScope(
  overrides: [
    driverByUserIdProvider.overrideWith(
      (ref, id) async => DriverModel(
        id: 'profile',
        userId: 'driver',
        totalDeliveries: 0,
        isAvailable: true,
        updatedAt: now,
      ),
    ),
    availableOrdersProvider.overrideWith(
      (ref, id) => Stream.value([
        _order('offer', now, status: 'confirmed', income: 42000),
      ]),
    ),
    driverOrdersProvider.overrideWith(
      (ref, id) => Stream.value([
        if (active) _order('active', now, status: 'delivering', income: 40000),
        _order('done', now, status: 'delivered', income: 35000),
        _order(
          'old',
          now.subtract(const Duration(days: 5)),
          status: 'delivered',
          income: 99000,
        ),
      ]),
    ),
    driverOrderRouteDistanceProvider.overrideWith(
      (ref, request) async =>
          const OrderRouteDistance(pickupMeters: 1200, deliveryMeters: 5400),
    ),
    driverAcceptanceStateProvider.overrideWith(
      (ref, id) => Stream.value(DriverAcceptanceState(serverNow: now)),
    ),
    driverWalletSummaryProvider.overrideWith(
      (ref) async => const DriverWalletSummary(
        availableBalance: 500000,
        heldBalance: 0,
        todayIncome: 35000,
      ),
    ),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: child!,
    ),
    home: RepaintBoundary(
      key: captureKey,
      child: Scaffold(
        backgroundColor: DriverStitchStyle.background,
        appBar: AppBar(
          backgroundColor: DriverStitchStyle.background,
          toolbarHeight: scale > 1 ? 72 : 64,
          leading: IconButton(
            onPressed: () {},
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Mở menu',
          ),
          title: const DriverAccountHeaderTitle(title: 'Đơn hàng'),
        ),
        body: const SafeArea(
          child: DriverOrdersBody(
            userId: 'driver',
            contentPadding: EdgeInsets.fromLTRB(16, 16, 16, 32),
            maxContentWidth: 512,
          ),
        ),
      ),
    ),
  ),
);

OrderModel _order(
  String id,
  DateTime now, {
  required String status,
  required int income,
}) => OrderModel(
  id: id,
  customerId: 'customer',
  driverId: status == 'confirmed' ? null : 'driver',
  status: status,
  offeredDriverId: status == 'confirmed' ? 'driver' : null,
  offerExpiresAt: status == 'confirmed'
      ? now.add(const Duration(seconds: 38))
      : null,
  pickupAddress: '12 Nguyễn Huệ, Quận 1',
  pickupLat: 10.77,
  pickupLng: 106.70,
  deliveryAddress: '45 Điện Biên Phủ, Bình Thạnh',
  deliveryLat: 10.78,
  deliveryLng: 106.71,
  trackingCode: 'GH-$id',
  createdAt: now,
  updatedAt: now,
  actualDeliveredAt: status == 'delivered' ? now : null,
  itemName: 'Tài liệu văn phòng',
  itemCategory: 'document',
  note: status == 'delivering' ? 'Gọi trước khi giao.' : null,
  deliveryFee: 50000,
  driverNetEarning: income,
  receiverCollectionAmount: 250000,
  serviceType: 'standard',
  paymentMethod: 'cash',
);

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final picture = await boundary.toImage(pixelRatio: 2);
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    final file = File('../../.tmp/driver_orders_stitch/$name');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}
