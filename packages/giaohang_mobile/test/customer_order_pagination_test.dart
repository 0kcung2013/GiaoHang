import 'helpers/customer_order_page_fixtures.dart';
import 'dart:io';
import 'helpers/utraffic_capture_fonts.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/customer/screens/home/home_screen.dart';
import 'package:giaohang_mobile/features/customer/screens/order/utils/order_history_filter.dart';
import 'package:giaohang_mobile/features/customer/screens/order/widgets/order_hub_controls.dart';
import 'package:giaohang_mobile/features/customer/screens/order/widgets/order_hub_list.dart';

OrderModel fixtureOrder(int index) => OrderModel(
  id: 'order-$index',
  customerId: 'customer',
  status: 'pending',
  pickupAddress: '124 Đường Dương Đình Hội, Thủ Đức',
  pickupLat: 10.78,
  pickupLng: 106.7,
  deliveryAddress: '58 Lê Lợi, Quận 1, TP. Hồ Chí Minh',
  deliveryLat: 10.79,
  deliveryLng: 106.71,
  createdAt: DateTime.now().subtract(Duration(seconds: index)),
  updatedAt: DateTime.now(),
  trackingCode: 'GH-${10539 - index}',
  recipientName: 'Nguyễn Minh Anh',
  recipientPhone: '0901234567',
  itemName: index.isEven ? 'Hộp bánh sinh nhật' : 'Tài liệu văn phòng',
  deliveryFee: 35000,
  serviceType: 'standard',
  paymentMethod: 'cash',
);

Widget harness(List<OrderModel> orders, {double scale = 1}) => ProviderScope(
  overrides: [
    orderPageFixtureOverride,
    customerOrdersProvider('customer').overrideWith((ref) async => orders),
    ordersRealtimeProvider('customer').overrideWith((ref) async {}),
  ],
  child: MaterialApp(
    theme: ThemeData(fontFamily: 'Roboto'),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: RepaintBoundary(
      key: const Key('capture-orders'),
      child: CustomerHomeScreen(
        initialTab: 1,
        pages: const [SizedBox(), _ListHarness(), SizedBox(), SizedBox()],
      ),
    ),
  ),
);

class _ListHarness extends StatefulWidget {
  const _ListHarness();
  @override
  State<_ListHarness> createState() => _ListHarnessState();
}

class _ListHarnessState extends State<_ListHarness> {
  final controller = TextEditingController();
  String query = '';
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: OrderHubControls(
          controller: controller,
          history: false,
          onSearch: (v) => setState(() => query = v),
          onTab: (_) {},
          onCreate: () {},
        ),
      ),
      Expanded(
        child: OrderHubList(
          customerId: 'customer',
          history: false,
          query: query,
          filter: const OrderHistoryFilter(),
          onFilter: (_) {},
        ),
      ),
    ],
  );
}

void main() {
  setUpAll(prepareUtrafficCaptureFonts);
  testWidgets(
    'five orders per page, boundaries, search reset and correct count',
    (tester) async {
      await tester.pumpWidget(harness(List.generate(12, fixtureOrder)));
      await tester.pumpAndSettle();
      expect(find.text('1–5 / 12 đơn'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == 'Trang trước',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Trang sau'));
      await tester.pumpAndSettle();
      expect(find.text('6–10 / 12 đơn'), findsOneWidget);
      expect(find.text('GH-10534'), findsOneWidget);
      expect(find.text('GH-10539'), findsNothing);
      await tester.tap(find.byTooltip('Trang sau'));
      await tester.pumpAndSettle();
      expect(find.text('11–12 / 12 đơn'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find
                  .ancestor(
                    of: find.byTooltip('Trang sau'),
                    matching: find.byType(IconButton),
                  )
                  .first,
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextField).first, 'GH-10539');
      await tester.pumpAndSettle();
      expect(find.text('1–1 / 1 đơn'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Text && widget.data == 'GH-10539',
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).first, 'unknown');
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy đơn hàng'), findsOneWidget);
      expect(find.byTooltip('Trang sau'), findsNothing);
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 768),
  ]) {
    testWidgets('paginated orders fit $size at large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        harness(List.generate(12, fixtureOrder), scale: 1.6),
      );
      await tester.pumpAndSettle();
      if (tester.takeException() case final Object error) {
        throw error;
      }
      await tester.tap(find.byTooltip('Trang sau'));
      await tester.pumpAndSettle();
      expect(find.text('6–10 / 12 đơn'), findsOneWidget);
      if (tester.takeException() case final Object error) {
        throw error;
      }
    });
  }
  testWidgets('capture representative rendered orders', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(harness(List.generate(12, fixtureOrder)));
    await tester.pumpAndSettle();
    if (Platform.environment['CAPTURE_ORDER_UI'] == '1') {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('capture-orders')),
      );
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '../../artifacts/customer_orders_compact_390.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        img.dispose();
      });
    }
    if (tester.takeException() case final Object error) {
      throw error;
    }
  });
}
