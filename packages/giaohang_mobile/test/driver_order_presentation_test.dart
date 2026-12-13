import 'dart:async';

import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/models/order_route_distance.dart';
import 'package:giaohang_mobile/features/driver/screens/home/providers/driver_order_route_distance_provider.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/driver_accepted_order_screen.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/driver_navigation_screen.dart';
import 'package:giaohang_mobile/core/providers/location_providers.dart';
import 'package:giaohang_mobile/core/utils/money_formatter.dart';
import 'package:giaohang_mobile/core/widgets/order_cargo_info_block.dart';
import 'package:giaohang_mobile/core/widgets/stored_media_image.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_order_card.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_order_offer_summary.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_incoming_offer_presentation.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_navigation_view.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_order_details_content.dart';
import 'package:giaohang_mobile/features/driver/widgets/driver_swipe_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('reaccepting an order waits for the latest driver assignment', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const orderId = 'order-1';
    var latestOrder = Completer<OrderModel?>();
    var reads = 0;
    final container = ProviderContainer(
      overrides: [
        orderByIdProvider(orderId).overrideWith((ref) async {
          if (reads++ == 0) return _order();
          return latestOrder.future;
        }),
        currentPositionProvider.overrideWith((ref) async => null),
      ],
    );
    addTearDown(container.dispose);
    await container.read(orderByIdProvider(orderId).future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: prepareDriverAcceptedOrderNavigation(
                  context,
                  orderId,
                  driverUserId: 'driver-2',
                ),
                child: const Text('Open accepted order'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open accepted order'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(reads, 2);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(DriverNavigationScreen), findsNothing);

    latestOrder.complete(_order().copyWith(driverId: 'driver-2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final navigation = tester.widget<DriverNavigationScreen>(
      find.byType(DriverNavigationScreen),
    );
    expect(navigation.order.driverId, 'driver-2');
    expect(navigation.order.status, 'assigned');

    latestOrder = Completer<OrderModel?>();
    container.invalidate(orderByIdProvider(orderId));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    latestOrder.complete(_order());
    await tester.pumpAndSettle();
    expect(find.byType(DriverNavigationScreen), findsNothing);
    expect(
      find.text(DriverOrderPresentationStrings.assignmentChanged),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('acceptance navigation survives Realtime removing the offer', (
    tester,
  ) async {
    late VoidCallback openAccepted;
    late StateSetter update;
    var showOffer = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [orderByIdProvider.overrideWith((ref, id) async => null)],
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Scaffold(
                body: showOffer
                    ? Builder(
                        builder: (context) {
                          openAccepted = prepareDriverAcceptedOrderNavigation(
                            context,
                            'order-1',
                            driverUserId: 'driver-1',
                          );
                          return const Text('Offer');
                        },
                      )
                    : const SizedBox(),
              );
            },
          ),
        ),
      ),
    );
    update(() => showOffer = false);
    await tester.pump();
    openAccepted();
    await tester.pumpAndSettle();
    expect(find.byType(DriverAcceptedOrderScreen), findsOneWidget);
    expect(find.text(DriverOrderPresentationStrings.loadError), findsOneWidget);
    expect(find.text(_order().itemName!), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final status in ['pending', 'confirmed']) {
    testWidgets('$status cards hide cargo and show net earnings', (
      tester,
    ) async {
      final order = _order().copyWith(status: status);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            driverOrderRouteDistanceProvider.overrideWith(
              (ref, request) async => const OrderRouteDistance(
                pickupMeters: 1200,
                deliveryMeters: 750,
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: DriverOrderCard(order: order)),
            ),
          ),
        ),
      );
      expect(find.text(formatVnd(order.driverNetEarning)), findsOneWidget);
      expect(find.text(formatVnd(order.deliveryFee)), findsNothing);
      expect(find.text(order.itemName!), findsNothing);
      expect(find.text(order.itemDescription!), findsNothing);
      expect(find.byType(OrderCargoInfoBlock), findsNothing);
      expect(find.byType(StoredMediaImage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'MAP and back keep the map mounted and the delivery action intact',
    (tester) async {
      var mapMounts = 0;
      var exits = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: DriverNavigationView(
              showOrderDetails: true,
              order: _order(),
              map: _MapProbe(onMount: () => mapMounts++),
              arrivedAtTarget: false,
              isUpdatingStatus: false,
              onBack: () => exits++,
              onFitMap: () {},
              onPrimaryAction: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(DriverOrderDetailsContent), findsOneWidget);
      expect(find.text(_order().itemName!), findsOneWidget);
      expect(find.byType(StoredMediaImage), findsOneWidget);
      final action = tester.state(find.byType(DriverSwipeAction));
      expect(mapMounts, 1);

      await tester.tap(find.byKey(const ValueKey('driver-open-map')));
      await tester.pump();
      expect(find.byType(DriverOrderDetailsContent), findsNothing);
      expect(find.byKey(const ValueKey('map-probe')), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pump();
      expect(find.byType(DriverOrderDetailsContent), findsOneWidget);
      expect(mapMounts, 1);
      expect(tester.state(find.byType(DriverSwipeAction)), same(action));
      expect(exits, 0);
      await tester.tap(find.byTooltip('Quay lại'));
      expect(exits, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('offer and details fit $size at text scale $scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        Widget wrap(Widget child) => ProviderScope(
          overrides: [
            driverOrderRouteDistanceProvider.overrideWith(
              (ref, request) async => const OrderRouteDistance(
                pickupMeters: 1200,
                deliveryMeters: 750,
              ),
            ),
          ],
          child: MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: child,
            ),
          ),
        );
        await tester.pumpWidget(
          wrap(
            DriverIncomingOfferPresentation(
              order: _order(),
              actions: FilledButton(
                onPressed: () {},
                child: const Text('Nhận đơn'),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text(_order().itemName!), findsNothing);
        await tester.pumpWidget(
          wrap(
            DriverNavigationView(
              showOrderDetails: true,
              order: _order(),
              map: const ColoredBox(color: Colors.white),
              arrivedAtTarget: false,
              isUpdatingStatus: false,
              onBack: () {},
              onFitMap: () {},
              onPrimaryAction: () {},
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          tester
              .getRect(
                find.byKey(const Key('driver-navigation-primary-action')),
              )
              .bottom,
          lessThanOrEqualTo(size.height),
        );
        await tester.tap(find.byKey(const ValueKey('driver-open-map')));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('missing cargo uses an explicit empty state', (tester) async {
    final order = OrderModel.fromJson({
      ..._order().toJson(),
      'item_name': null,
      'item_category': null,
      'item_description': null,
      'item_image_url': null,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DriverOrderDetailsContent(order: order)),
      ),
    );
    expect(
      find.text(DriverOrderPresentationStrings.emptyCargo),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'redesigned order details renders Stitch route, package, quick actions and finance breakdown',
    (tester) async {
      var callTapped = 0;
      final order = _order().copyWith(status: 'delivering');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: DriverNavigationView(
              showOrderDetails: true,
              order: order,
              pickupConfirmed: true,
              map: const ColoredBox(color: Colors.white),
              arrivedAtTarget: false,
              isUpdatingStatus: false,
              onBack: () {},
              onFitMap: () {},
              onPrimaryAction: () {},
              onContact: () => callTapped++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chi tiết đơn hàng'), findsOneWidget);
      expect(find.text('Lộ trình di chuyển'), findsOneWidget);
      expect(find.text('ĐIỂM LẤY HÀNG (ĐÃ LẤY)'), findsOneWidget);
      expect(find.text('ĐIỂM GIAO HÀNG'), findsOneWidget);
      expect(find.text('Kiện hàng & Lưu ý giao nhận'), findsOneWidget);
      expect(find.text('GHI CHÚ CỦA KHÁCH HÀNG'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('driver-detail-call-action')),
      );
      await tester.tap(find.byKey(const Key('driver-detail-call-action')));
      expect(callTapped, 1);
      expect(find.byKey(const Key('driver-detail-chat-action')), findsNothing);
      expect(find.byKey(const Key('driver-detail-risk-action')), findsNothing);
      final call = find.byKey(const Key('driver-detail-call-action'));
      final support = find.byKey(const Key('driver-detail-support-action'));
      expect(tester.getTopLeft(call).dy, tester.getTopLeft(support).dy);

      await tester.tap(support);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('driver-help-assistant-option')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('driver-help-risk-option')), findsOneWidget);
      await tester.tap(find.byKey(const Key('driver-help-assistant-option')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('assistant-support-order')), findsOneWidget);
      expect(find.textContaining(order.trackingCode), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Bảng kê tài chính đơn hàng'));
      expect(find.text('Bảng kê tài chính đơn hàng'), findsOneWidget);
      expect(
        find.text('+${formatVnd(order.driverNetEarning)}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'redelivery opens map directly and back returns to compact order details',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: DriverNavigationView(
              showOrderDetails: true,
              initialShowMap: true,
              order: _order().copyWith(status: 'delivering'),
              map: _MapProbe(onMount: () {}),
              arrivedAtTarget: false,
              isUpdatingStatus: false,
              onBack: () {},
              onFitMap: () {},
              onPrimaryAction: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(DriverOrderDetailsContent), findsNothing);
      expect(find.byKey(const ValueKey('map-probe')), findsOneWidget);

      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pump();
      expect(find.byType(DriverOrderDetailsContent), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'driver map hides arrival confirmation shortcut pill when arrived at target',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: DriverNavigationView(
              showOrderDetails: true,
              initialShowMap: true,
              order: _order().copyWith(status: 'delivering'),
              map: _MapProbe(onMount: () {}),
              arrivedAtTarget: true,
              showMapStart: true,
              isUpdatingStatus: false,
              onBack: () {},
              onFitMap: () {},
              onPrimaryAction: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('driver-map-confirm-arrival-shortcut')),
        findsNothing,
      );
      expect(find.text('Đã đến nơi · Xác nhận'), findsNothing);
      expect(find.byTooltip('Quay lại'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

OrderModel _order() => OrderModel(
  id: 'order-1',
  customerId: 'customer-1',
  driverId: 'driver-1',
  status: 'assigned',
  trackingCode: 'GH-001',
  pickupAddress: '781 Nguyễn Chí Thanh, phường Tân An, Thủ Dầu Một',
  pickupLat: 10.773,
  pickupLng: 106.703,
  deliveryAddress:
      'Hẻm Lò Heo, đường Tân Định 041, khu phố 2, Bến Cát, Bình Dương',
  deliveryLat: 10.771,
  deliveryLng: 106.698,
  itemName: 'Hộp bánh sinh nhật',
  itemCategory: 'food',
  itemDescription:
      'Giữ hộp thẳng đứng khi vận chuyển. Không đặt vật nặng lên trên.',
  itemImageUrl: 'https://example.com/cargo.png',
  note: 'Gọi người nhận trước khi đến.',
  deliveryFee: 50000,
  driverNetEarning: 42500,
  driverAdvanceAmount: 150000,
  receiverCollectionAmount: 200000,
  serviceType: 'standard',
  paymentMethod: 'cash',
  createdAt: DateTime(2026, 10, 8),
  updatedAt: DateTime(2026, 10, 8),
);

class _MapProbe extends StatefulWidget {
  const _MapProbe({required this.onMount});
  final VoidCallback onMount;
  @override
  State<_MapProbe> createState() => _MapProbeState();
}

class _MapProbeState extends State<_MapProbe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(key: ValueKey('map-probe'), color: Colors.white);
}
