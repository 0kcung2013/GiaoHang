import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/features/customer/business/business_repository.dart';
import 'package:giaohang_mobile/features/customer/business/business_overview_providers.dart';
import 'package:giaohang_mobile/features/customer/business/models/business_overview.dart';
import 'package:giaohang_mobile/core/models/customer_wallet.dart';
import 'package:giaohang_mobile/features/customer/business/business_strings.dart';
import 'package:giaohang_mobile/features/customer/business/widgets/business_owner_dashboard.dart';
import 'package:giaohang_mobile/features/customer/screens/dashboard/dashboard_strings.dart';
import 'package:giaohang_mobile/features/customer/screens/dashboard/widgets/dashboard_create_delivery_hero.dart';
import 'package:giaohang_mobile/features/customer/screens/dashboard/widgets/dashboard_hero.dart';
import 'package:giaohang_mobile/features/customer/screens/dashboard/widgets/dashboard_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'helpers/customer_account_fixtures.dart';

void main() {
  setUpAll(() async {
    await loadCustomerAccountTestFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  testWidgets('customer dashboard content fits a small phone', (tester) async {
    await _setTestViewport(tester, const Size(320, 568));

    await tester.pumpWidget(
      const _SectionPreview(
        textScaler: TextScaler.noScaling,
        child: DashboardCreateDeliveryHero(isFirstDelivery: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(DashboardStrings.heroTitle), findsOneWidget);
    expect(find.text(DashboardStrings.createDelivery), findsOneWidget);
    expect(find.text(DashboardStrings.pickupPrompt), findsOneWidget);
    expect(find.text(DashboardStrings.deliveryPrompt), findsOneWidget);
    expect(find.text(DashboardStrings.servicePromiseTitle), findsNothing);
    expect(find.text('Giao gần đây'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DashboardCreateDeliveryHero),
        matching: find.byWidgetPredicate((widget) {
          return widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient != null;
        }),
      ),
      findsNothing,
      reason: 'customer hero should use one continuous cream background',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('active delivery card stays compact on the customer home', (
    tester,
  ) async {
    await _setTestViewport(tester, const Size(375, 900));
    final order = _activeOrder();

    await tester.pumpWidget(
      ProviderScope(
        child: _SectionPreview(
          textScaler: TextScaler.linear(1.6),
          child: DashboardActiveDeliveryCard(activeOrders: [order]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đang chờ xác nhận'), findsOneWidget);
    expect(find.text(order.pickupAddress), findsOneWidget);
    expect(find.text(order.deliveryAddress), findsOneWidget);
    expect(find.text(DashboardStrings.trackDelivery), findsOneWidget);
    expect(find.text(DashboardStrings.seeAllDeliveries), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard hero supports large text on a short phone', (
    tester,
  ) async {
    await _setTestViewport(tester, const Size(320, 568));

    await tester.pumpWidget(
      const _SectionPreview(
        textScaler: TextScaler.linear(1.6),
        child: DashboardCreateDeliveryHero(isFirstDelivery: true),
      ),
    );
    await tester.pumpAndSettle();
    final createButton = find.text(DashboardStrings.createDelivery);
    expect(tester.getRect(createButton).bottom, lessThan(320));
    expect(tester.takeException(), isNull, reason: 'hero must not overflow');
  });

  testWidgets('dashboard links open the create, tracking and orders routes', (
    tester,
  ) async {
    await _setTestViewport(tester, const Size(320, 568));
    final older = _activeOrder(id: 'older', trackingCode: 'GH-10081');
    final priority = _activeOrder(
      id: 'priority',
      trackingCode: 'GH 10082',
      updatedAt: older.updatedAt.add(const Duration(minutes: 1)),
    );
    final router = GoRouter(
      initialLocation: '/customer-home',
      routes: [
        GoRoute(
          path: '/customer-home',
          builder: (context, state) {
            final tab = state.uri.queryParameters['tab'];
            if (tab == 'orders') return const Scaffold(body: Text('Orders'));
            if (tab == 'tracking') {
              return Scaffold(body: Text(state.uri.queryParameters['code']!));
            }
            return _DashboardPreview(orders: [older, priority]);
          },
        ),
        GoRoute(
          path: '/customer/create-order',
          builder: (context, state) => const Scaffold(body: Text('Create')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    final status = find.text('Đang chờ xác nhận');
    expect(tester.getRect(status).bottom, lessThan(450));
    expect(find.text(priority.trackingCode), findsOneWidget);
    expect(find.text(older.trackingCode), findsNothing);

    for (final label in [
      DashboardStrings.pickupPrompt,
      DashboardStrings.createDelivery,
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('Create'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }

    final track = find.text(DashboardStrings.trackDelivery);
    await tester.ensureVisible(track);
    await tester.tap(track);
    await tester.pumpAndSettle();
    expect(find.text(priority.trackingCode), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.queryParameters, {
      'tab': 'tracking',
      'code': priority.trackingCode,
    });

    router.go('/customer-home');
    await tester.pumpAndSettle();
    final seeAll = find.text(DashboardStrings.seeAllDeliveries);
    await tester.ensureVisible(seeAll);
    await tester.tap(seeAll);
    await tester.pumpAndSettle();
    expect(find.text('Orders'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard load error keeps a retry action at large text', (
    tester,
  ) async {
    await _setTestViewport(tester, const Size(320, 568));
    var retryCount = 0;
    await tester.pumpWidget(
      _SectionPreview(
        textScaler: TextScaler.linear(1.6),
        child: DashboardError(onRetry: () => retryCount++),
      ),
    );
    await tester.tap(find.text(DashboardStrings.retry));
    expect(retryCount, 1);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('owner dashboard prioritizes employees at ${size.width}px', (
      tester,
    ) async {
      await _setTestViewport(tester, size);
      const employee = 'nhanvien@example.com';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessWorkspaceProvider.overrideWith(
              (ref) async => const BusinessWorkspace(
                ownerId: 'owner',
                isOwner: true,
                businessName: 'Cửa hàng',
                members: [
                  BusinessMembership(
                    id: 'member-1',
                    memberId: 'employee',
                    email: employee,
                    status: 'active',
                  ),
                ],
              ),
            ),
            businessDashboardOrderCountProvider.overrideWith(
              (ref, _) async => 137,
            ),
            businessOverviewProvider.overrideWith(
              (ref, _) async => BusinessOverview.fromRows([
                {
                  'created_at': DateTime.now().toUtc().toIso8601String(),
                  'status': 'cancelled',
                  'created_by_user_id': 'employee',
                },
                {
                  'created_at': DateTime.now().toUtc().toIso8601String(),
                  'status': 'delivering',
                  'created_by_user_id': 'employee',
                },
              ], VietnamTime.now()),
            ),
            businessWalletSummaryProvider.overrideWith(
              (ref) async => const CustomerWalletSummary(
                availableBalance: 50000,
                totalReceived: 0,
              ),
            ),
          ],
          child: const _SectionPreview(
            textScaler: TextScaler.linear(1.6),
            child: BusinessOwnerDashboard(ownerId: 'owner'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(BusinessText.employeeActivity), findsOneWidget);
      expect(find.text(employee), findsOneWidget);
      expect(find.text('137'), findsOneWidget);
      expect(find.text('Cửa hàng'), findsNothing);
      expect(find.textContaining('GH-10220'), findsNothing);
      expect(find.byType(DashboardCreateDeliveryHero), findsNothing);
      // Tổng quan nổi bật nằm trên hoạt động nhân viên; việc cần xử lý lên trước.
      expect(
        tester.getTopLeft(find.text(BusinessText.todayOrders)).dy,
        lessThan(tester.getTopLeft(find.text(BusinessText.attention)).dy),
      );
      expect(
        tester.getTopLeft(find.text(BusinessText.attention)).dy,
        lessThan(
          tester.getTopLeft(find.text(BusinessText.employeeActivity)).dy,
        ),
      );
      expect(find.text(BusinessText.cancelledToday(1)), findsOneWidget);
      expect(find.text(BusinessText.lowWallet), findsOneWidget);
      expect(
        find.text(
          '${BusinessText.ordersToday(2)} · ${BusinessText.ordersMonth(2)}',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _setTestViewport(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

class _SectionPreview extends StatelessWidget {
  const _SectionPreview({required this.textScaler, required this.child});

  final TextScaler textScaler;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Builder(
        builder: (context) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardPreview extends StatelessWidget {
  const _DashboardPreview({required this.orders});

  final List<OrderModel> orders;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const DashboardCreateDeliveryHero(isFirstDelivery: false),
              const SizedBox(height: 16),
              DashboardActiveDeliveryCard(activeOrders: orders),
            ],
          ),
        ),
      ),
    );
  }
}

OrderModel _activeOrder({
  String id = 'order-12345678',
  String trackingCode = 'GH-10082',
  DateTime? updatedAt,
}) {
  final now = DateTime.now();
  return OrderModel(
    id: id,
    customerId: 'customer-1',
    status: 'pending',
    pickupAddress: 'Cổng sau, Hiệp An 2, Phường Phú An',
    pickupLat: 10.98,
    pickupLng: 106.67,
    deliveryAddress: '123 Tân An 6, Phường Phú An',
    deliveryLat: 10.99,
    deliveryLng: 106.69,
    totalPrice: 45000,
    createdAt: now,
    trackingCode: trackingCode,
    deliveryFee: 45000,
    serviceType: 'standard',
    paymentMethod: 'cash',
    updatedAt: updatedAt ?? now,
  );
}
