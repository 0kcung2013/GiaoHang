import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_business/giaohang_business.dart';
import 'package:giaohang_business/src/data/business_repository.dart'
    show SupabaseBusinessRepository;
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'tracking history uses only the owner workspace and their own personal orders',
    () async {
      final requests = <Uri>[];
      final client = SupabaseClient(
        'https://supabase.example',
        'test-key',
        httpClient: MockClient((request) async {
          requests.add(request.url);
          return http.Response(
            jsonEncode([_personalOrder]),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final repo = SupabaseBusinessRepository(client, _owner);
      await repo.orders(null, tracking: 'GH-105');
      await repo.order(_personalOrder['id']! as String);
      final today = DateTime(2026, 12, 8);
      await repo.orders(DateTimeRange(start: today, end: today));
      final ownerScope =
          '(business_owner_id.eq.$_owner,'
          'and(business_owner_id.is.null,customer_id.eq.$_owner))';
      expect(requests[0].queryParameters['or'], ownerScope);
      expect(requests[0].queryParameters['tracking_code'], 'ilike.%GH-105%');
      expect(requests[1].queryParameters['or'], ownerScope);
      expect(requests[2].queryParameters['or'], isNull);
      expect(requests[2].queryParameters['business_owner_id'], 'eq.$_owner');
    },
  );

  test('exception query scopes and filters orders before pagination', () async {
    final client = SupabaseClient(
      'https://supabase.example',
      'test-key',
      httpClient: MockClient((request) async {
        final params = request.url.queryParameters;
        expect(request.url.path, '/rest/v1/orders');
        expect(params['business_owner_id'], 'eq.$_owner');
        expect(params['created_at'], isNull);
        expect(
          params['or'],
          '(status.in.(return_approved,returning),'
          'and(status.eq.delivering,estimated_delivery_at.lt.2026-12-08T05:00:00.000Z))',
        );
        expect(params['offset'], '50');
        expect(params['order'], startsWith('updated_at.desc'));
        return http.Response(
          jsonEncode([_order]),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    final date = DateTime(2026, 12, 8);
    final page = await SupabaseBusinessRepository(client, _owner).orders(
      DateTimeRange(start: date, end: date),
      attentionAt: DateTime.utc(2026, 12, 8, 5),
      offset: 50,
    );
    expect(page.rows.single['id'], _order['id']);
  });

  test(
    'COD settlement lists the unpaid part of each delivered order',
    () async {
      final client = SupabaseClient(
        'https://supabase.example',
        'test-key',
        httpClient: MockClient((request) async {
          final isSummary = request.url.path.endsWith(
            'get_customer_wallet_summary',
          );
          if (!isSummary) {
            final params = request.url.queryParameters;
            expect(params['customer_id'], 'eq.$_owner');
            expect(params['transaction_type'], 'eq.delivery_credit');
            expect(params['status'], 'eq.completed');
            expect(params['order_id'], 'in.("partial","unpaid","paid")');
          }
          return http.Response(
            jsonEncode(
              isSummary
                  ? {'available_balance': 500}
                  : [
                      {
                        'id': 'credit-1',
                        'order_id': 'partial',
                        'available_delta': 40,
                      },
                      {
                        'id': 'credit-2',
                        'order_id': 'paid',
                        'available_delta': 100,
                      },
                    ],
            ),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final today = DateTime.utc(2026, 12, 8);
      final fixture = await _PortalFixture().financeSnapshot(
        DateTimeRange(start: today, end: today),
      );
      final sample = fixture.orders.single.toJson();
      final snapshot = BusinessFinanceSnapshot([
        for (final (id, date, status) in [
          ('partial', today, 'delivered'),
          ('unpaid', today.subtract(const Duration(days: 1)), 'delivered'),
          ('paid', today, 'delivered'),
          ('returned', today, 'returned'),
        ])
          BusinessReportOrder.fromJson({
            ...sample,
            'id': id,
            'tracking_code': id,
            'event_at': date.toIso8601String(),
            'status': status,
            'cod_collection_amount': 100,
          }),
      ]);
      final result = await SupabaseBusinessRepository(
        client,
        _owner,
      ).settlement(snapshot);
      expect(result.credited, 140);
      expect(result.pending, 160);
      expect(result.pendingOrders.map((row) => row.order.id), [
        'unpaid',
        'partial',
      ]);
      expect(result.pendingOrders.last.credited, 40);
    },
  );

  test('shared portal ships its two illustration assets', () async {
    for (final name in ['business_campus_route', 'business_metric_icons']) {
      final asset = await rootBundle.load(
        'packages/giaohang_business/assets/business/$name.webp',
      );
      expect(asset.lengthInBytes, greaterThan(0));
    }
  });

  test('the owner portal is separate from employee and operations access', () {
    for (final (role, type) in [
      ('customer', 'individual'),
      ('support', null),
      ('admin', null),
      ('driver', null),
    ]) {
      expect(
        businessPortalRedirect(
          path: '/business/finance',
          role: role,
          customerType: type,
        ),
        '/unauthorized',
      );
    }
    expect(
      businessPortalRedirect(
        path: '/login',
        role: 'customer',
        customerType: 'business',
      ),
      '/business',
    );
    expect(
      businessPortalRedirect(
        path: '/admin-home',
        role: 'customer',
        customerType: 'business',
      ),
      '/business',
    );
    expect(
      businessPortalRedirect(
        path: '/business/finance',
        role: 'customer',
        customerType: 'business',
      ),
      isNull,
    );
    expect(
      businessPortalRedirect(
        path: '/support-overview',
        role: 'support',
        customerType: null,
      ),
      isNull,
    );
  });

  testWidgets(
    'initial desktop overview links all four buildings to working pages',
    (tester) async {
      final router = await _openPortal(tester, const Size(1440, 960));
      expect(find.byKey(const ValueKey('business-search')), findsOneWidget);
      final search = tester.getCenter(
        find.byKey(const ValueKey('business-search')),
      );
      final account = tester.getCenter(find.byTooltip('Chủ doanh nghiệp'));
      expect((search.dy - account.dy).abs(), lessThan(8));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('campus-orders'))).dy,
        lessThan(tester.getTopLeft(find.text('Đơn tạo hôm nay')).dy),
      );
      expect(find.text('1.245.000 đ'), findsWidgets);
      expect(find.text('8.450.000 đ'), findsWidgets);
      expect(find.text('GH-10647'), findsOneWidget);
      expect(find.text('Minh Anh'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is LinearProgressIndicator && widget.value == null,
        ),
        findsNothing,
      );

      for (final section in BusinessSection.values) {
        await tester.tap(find.byKey(ValueKey('campus-${section.segment}')));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, section.path);
        expect(find.text(section.label), findsWidgets);
        expect(
          find.byKey(ValueKey('business-tab-${section.segment}')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        router.go(businessHomePath);
        await tester.pumpAndSettle();
      }

      final returns = find.text('Hoàn hàng');
      await tester.ensureVisible(returns);
      await tester.tap(returns);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.queryParameters['status'],
        'returns',
      );
      expect(
        router.routeInformationProvider.value.uri.queryParameters['period'],
        'today',
      );
      final row = find.text('GH-10647');
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết đơn'), findsOneWidget);
      expect(find.text('Đã hoàn hàng'), findsWidgets);
      expect(find.text('Dòng thời gian'), findsOneWidget);
      expect(find.text('Tài xế đã bàn giao'), findsOneWidget);
      final support = find.text('Gửi yêu cầu hỗ trợ');
      await tester.ensureVisible(support);
      await tester.tap(support);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), 'Kiểm tra phiếu hoàn');
      await tester.enterText(fields.at(1), 'Nhờ kiểm tra chứng từ của đơn.');
      await tester.tap(find.text('Gửi yêu cầu'));
      await tester.pumpAndSettle();
      expect(find.text('Đã gửi yêu cầu hỗ trợ.'), findsOneWidget);
      expect(find.text('Kiểm tra phiếu hoàn'), findsOneWidget);
      final reconcile = find.text('Đối soát đơn');
      await tester.ensureVisible(reconcile);
      await tester.tap(reconcile);
      await tester.pumpAndSettle();
      expect(find.text('Đối soát đơn GH-10647'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'small screen and large text retain a usable entry to each area',
    (tester) async {
      final router = await _openPortal(
        tester,
        const Size(320, 680),
        textScale: 1.5,
      );
      final finance = find.byKey(const ValueKey('campus-finance'));
      await tester.ensureVisible(finance);
      await tester.tap(finance);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/business/finance',
      );
      expect(find.text('1.245.000 đ'), findsOneWidget);
    },
  );

  testWidgets(
    'owner search opens a matching order and can create a pending invitation',
    (tester) async {
      final router = await _openPortal(
        tester,
        const Size(390, 844),
        textScale: 1.6,
      );
      final field = find.byKey(const ValueKey('business-search'));
      await tester.enterText(field, 'gh10647');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'GH-10647').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết đơn'), findsOneWidget);

      router.go(BusinessSection.people.path);
      await tester.pumpAndSettle();
      final invite = find.text('Mời nhân viên');
      await tester.ensureVisible(invite);
      await tester.tap(invite);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'nhanvien@example.com',
      );
      await tester.tap(find.text('Tạo lời mời'));
      await tester.pumpAndSettle();
      expect(find.text('nhanvien@example.com'), findsOneWidget);
    },
  );

  testWidgets('compact landscape keeps the portal usable', (tester) async {
    final router = await _openPortal(
      tester,
      const Size(740, 340),
      textScale: 1.6,
    );
    for (final section in BusinessSection.values) {
      router.go(section.path);
      await tester.pumpAndSettle();
      expect(find.text(section.label), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'reports show money and order statuses for the selected dates only',
    (tester) async {
      final fixture = _PortalFixture(
        reportTotals: {
          '2026-10-02': (cost: 254160, cod: 100000),
          '2026-11-01': (cost: 49440, cod: 200000),
        },
      );
      final router = await _openPortal(
        tester,
        const Size(1440, 960),
        fixture: fixture,
      );
      router.go('/business/reports?start=2026-11-01&end=2026-11-30');
      await tester.pumpAndSettle();
      expect(fixture.reportFetches, [
        DateTimeRange(start: DateTime(2026, 11), end: DateTime(2026, 12)),
      ]);
      expect(find.text('Chi phí theo thời gian'), findsOneWidget);
      expect(find.text('Tiền thu hộ theo thời gian'), findsOneWidget);
      expect(find.text('Đơn theo trạng thái'), findsOneWidget);
      expect(
        find.byTooltip('1–4/11 · Chi phí gửi hàng: 49.440 đ'),
        findsOneWidget,
      );
      expect(find.byTooltip('1–4/11 · Tiền thu hộ: 200.000 đ'), findsOneWidget);
      expect(find.text('50k'), findsOneWidget);
      expect(find.text('Kỳ trước'), findsNothing);
      expect(find.text('So sánh hai kỳ'), findsNothing);
    },
  );

  testWidgets('returned order reconciles the original charge and refund', (
    tester,
  ) async {
    final router = await _openPortal(
      tester,
      const Size(1440, 960),
      fixture: _PortalFixture(returnedReport: true),
    );
    router.go(BusinessSection.reports.path);
    await tester.pumpAndSettle();
    final code = find.text('GH-10647');
    await tester.ensureVisible(code);
    await tester.pumpAndSettle();
    await tester.tap(code);
    await tester.pumpAndSettle();
    for (final label in [
      'Đã thanh toán',
      'Đã hoàn vào ví',
      'Đã chi sau hoàn',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    final reconciliation = find.byKey(const ValueKey('order-report-cash-flow'));
    for (final amount in ['30.900 đ', '15.900 đ', '15.000 đ']) {
      expect(
        find.descendant(of: reconciliation, matching: find.text(amount)),
        findsOneWidget,
      );
    }
    final entries = find.text('Xem các bút toán');
    await tester.ensureVisible(entries);
    await tester.pumpAndSettle();
    await tester.tap(entries);
    await tester.pumpAndSettle();
    final values = tester
        .widgetList<SelectableText>(
          find.descendant(
            of: reconciliation,
            matching: find.byType(SelectableText),
          ),
        )
        .map((text) => text.data);
    expect(values, ['-15.450 đ', '+15.450 đ', '-15.450 đ', '+450 đ']);
  });

  testWidgets('order map stays inside the business portal', (tester) async {
    final router = await _openPortal(
      tester,
      const Size(1440, 960),
      customerAccountLocation: '/customer-home',
    );
    final detail = "/business/orders/${_order['id']}";
    router.go(detail);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở bản đồ'));
    await tester.pumpAndSettle();
    expect(find.text('Bản đồ đơn GH-10647'), findsOneWidget);
    expect(find.text('Trang tài khoản'), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, detail);
    await tester.tap(find.byTooltip('Đóng bản đồ'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết đơn'), findsOneWidget);
  });

  for (final size in [const Size(1440, 960), const Size(390, 844)]) {
    testWidgets('report statement shows clear order amounts at ${size.width}', (
      tester,
    ) async {
      final fixture = _PortalFixture(
        reportTotals: {'2026-11-01': (cost: 49440, cod: 200000)},
      );
      final router = await _openPortal(tester, size, fixture: fixture);
      router.go('/business/reports?start=2026-11-01&end=2026-11-30');
      await tester.pumpAndSettle();
      expect(find.text('Chi phí gửi hàng'), findsWidgets);
      expect(find.text('Tiền thu hộ (COD)'), findsOneWidget);
      expect(find.text('Chi phí bạn chịu'), findsNothing);
      expect(find.textContaining('Cước và phí người nhận chịu'), findsNothing);

      final code = find.text('GH-10647');
      await tester.scrollUntilVisible(
        code,
        280,
        scrollable: find
            .descendant(
              of: find.byType(RefreshIndicator),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Chi tiết bảng kê'), findsOneWidget);
      final row = find.ancestor(of: code, matching: find.byType(ExpansionTile));
      for (final amount in ['49.440 đ', '200.000 đ']) {
        expect(
          find.descendant(of: row, matching: find.text(amount)),
          findsOneWidget,
        );
      }
      if (size.width > 800) {
        final date = tester.getTopLeft(find.text('Ngày ghi nhận'));
        final status = tester.getTopLeft(find.text('Trạng thái').last);
        expect(date.dx, lessThan(status.dx));
      }
      final payer = find.text('Bên thanh toán phí giao');
      expect(payer, findsNothing);
      await tester.ensureVisible(code);
      await tester.pumpAndSettle();
      await tester.tap(code);
      await tester.pumpAndSettle();
      await tester.ensureVisible(payer);
      await tester.pumpAndSettle();
      expect(payer.hitTestable(), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SelectableText && widget.data == 'Bên gửi',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(1440, 920), const Size(390, 844)]) {
    testWidgets('order detail groups route and payment at ${size.width}', (
      tester,
    ) async {
      final router = await _openPortal(tester, size);
      router.go("/business/orders/${_order['id']}");
      await tester.pumpAndSettle();
      final route = tester.getTopLeft(find.text('Tuyến giao hàng'));
      final payment = tester.getTopLeft(find.text('Thanh toán'));
      if (size.width > 800) {
        expect(payment.dy, closeTo(route.dy, 1));
        expect(payment.dx, greaterThan(route.dx));
      } else {
        expect(payment.dx, closeTo(route.dx, 1));
        expect(payment.dy, greaterThan(route.dy));
      }
      expect(find.text('Điểm lấy'), findsOneWidget);
      expect(find.text('Điểm giao'), findsOneWidget);
      expect(find.text('Đã hoàn hàng'), findsOneWidget);
      final track = find.text('Theo dõi đơn');
      await tester.ensureVisible(track);
      await tester.tap(track);
      await tester.pumpAndSettle();
      expect(find.text('Dòng thời gian').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an old tracking code is discoverable outside today', (
    tester,
  ) async {
    final fixture = _PortalFixture(oldOrderOnly: true);
    final router = await _openPortal(
      tester,
      const Size(1440, 960),
      fixture: fixture,
    );
    final overviewSearch = find.byKey(const ValueKey('business-search'));
    await tester.enterText(overviewSearch, 'gh 10647');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'GH-10647'), findsOneWidget);
    await tester.enterText(overviewSearch, 'GH–10647');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết đơn'), findsOneWidget);

    router.go('/business/orders?period=today');
    await tester.pumpAndSettle();
    final ordersSearch = find.byKey(const ValueKey('business-orders-search'));
    await tester.enterText(ordersSearch, 'gh10647');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('GH-10647'), findsOneWidget);
  });

  testWidgets(
    'department searches narrow the relevant list and can be cleared',
    (tester) async {
      final router = await _openPortal(tester, const Size(1440, 960));
      router.go(BusinessSection.people.location({'tab': 'pending'}));
      await tester.pumpAndSettle();
      final peopleSearch = find.byKey(
        const ValueKey('business-members-search'),
      );
      expect(find.text('moi@example.com'), findsOneWidget);
      await tester.enterText(peopleSearch, 'missing');
      await tester.pumpAndSettle();
      expect(
        find.text('Không tìm thấy nhân sự trong mục này.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('moi@example.com'), findsOneWidget);
      await tester.tap(find.text('Hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử lời mời và quyền'), findsOneWidget);
      expect(find.text('Mời nhân viên'), findsWidgets);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();

      router.go(BusinessSection.orders.path);
      await tester.pumpAndSettle();
      final ordersSearch = find.byKey(const ValueKey('business-orders-search'));
      await tester.enterText(ordersSearch, 'gh99999');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Không tìm thấy mã vận đơn trong lịch sử của bạn và doanh nghiệp.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(ordersSearch);
      await tester.enterText(ordersSearch, 'gh10647');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('GH-10647'), findsOneWidget);
      final by = find.byKey(const ValueKey('business-order-search-mode'));
      await tester.ensureVisible(by);
      await tester.tap(by);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Điện thoại người nhận').last);
      await tester.pumpAndSettle();
      await tester.enterText(ordersSearch, '912345678');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('GH-10647'), findsOneWidget);

      router.go(BusinessSection.finance.path);
      await tester.pumpAndSettle();
      final financeSearch = find.byKey(
        const ValueKey('business-finance-search'),
      );
      await tester.ensureVisible(financeSearch);
      await tester.enterText(financeSearch, 'doi chung');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Thanh toán phí giao hàng'), findsNothing);
      await tester.enterText(financeSearch, 'thanh toan gh10647');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Thanh toán phí giao hàng'), findsOneWidget);
      await tester.enterText(financeSearch, 'wallet refund');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Hoàn phí giao hàng'), findsOneWidget);

      router.go(BusinessSection.reports.path);
      await tester.pumpAndSettle();
      final reportSearch = find.byKey(const ValueKey('business-report-search'));
      await tester.scrollUntilVisible(
        reportSearch,
        280,
        scrollable: find
            .descendant(
              of: find.byType(RefreshIndicator),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.enterText(reportSearch, 'gh99999');
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy bản ghi phù hợp.'), findsOneWidget);
      await tester.enterText(reportSearch, 'GH10647');
      await tester.pumpAndSettle();
      expect(find.text('GH-10647'), findsOneWidget);
      expect(find.text('Tải kết quả lọc'), findsOneWidget);
      expect(find.text('Tổng theo bộ lọc'), findsOneWidget);
      final movements = find.text('Giao dịch tiền');
      await tester.ensureVisible(movements);
      await tester.tap(movements);
      await tester.pumpAndSettle();
      await tester.enterText(reportSearch, 'walletrefund');
      await tester.pumpAndSettle();
      expect(find.text('GH-10647'), findsOneWidget);
      await tester.enterText(reportSearch, 'wallet99999');
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy bản ghi phù hợp.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('finance search can expand beyond the current period', (
    tester,
  ) async {
    final fixture = _PortalFixture(oldOrderOnly: true);
    final router = await _openPortal(
      tester,
      const Size(1440, 960),
      fixture: fixture,
    );
    router.go('/business/finance?period=today');
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('business-finance-search'));
    await tester.ensureVisible(search);
    await tester.enterText(search, 'thanh toan');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final expand = find.widgetWithText(
      TextButton,
      'Tìm trong 365 ngày gần nhất',
    );
    await tester.ensureVisible(expand);
    await tester.pumpAndSettle();
    expect(find.text('Thanh toán phí giao hàng'), findsNothing);
    await tester.tap(expand);
    await tester.pumpAndSettle();
    expect(find.text('Thanh toán phí giao hàng'), findsOneWidget);
    final reset = find.text('Về kỳ đang xem');
    await tester.ensureVisible(reset);
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(find.text('Thanh toán phí giao hàng'), findsNothing);
  });

  testWidgets('Customer Web can return to its account from the portal menu', (
    tester,
  ) async {
    final router = await _openPortal(
      tester,
      const Size(390, 844),
      customerAccountLocation: '/customer-home?tab=account',
    );
    await tester.tap(find.byTooltip('Chủ doanh nghiệp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tài khoản GiaoHang'));
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.toString(),
      '/customer-home?tab=account',
    );
    expect(find.text('Trang tài khoản'), findsOneWidget);
  });

  testWidgets('compact finance opens wallet detail and period export options', (
    tester,
  ) async {
    final router = await _openPortal(
      tester,
      const Size(390, 844),
      textScale: 1.6,
    );
    router.go(BusinessSection.finance.location({'period': 'today'}));
    await tester.pumpAndSettle();

    final payment = find.text('Thanh toán phí giao hàng');
    await tester.ensureVisible(payment);
    await tester.tap(payment);
    await tester.pumpAndSettle();
    expect(find.text('Số dư trước'), findsOneWidget);
    expect(find.text('Số dư sau'), findsOneWidget);
    await tester.tap(find.text('Xem đơn'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết đơn'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    final statement = find.text('Mở bảng kê');
    await tester.ensureVisible(statement);
    await tester.tap(statement);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/business/reports');
    final query = router.routeInformationProvider.value.uri.queryParameters;
    expect(query['start'], isNotNull);
    expect(query['start'], query['end']);
    final export = find.text('Tải bảng kê');
    await tester.scrollUntilVisible(
      export,
      320,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(export), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(export);
    await tester.pumpAndSettle();
    expect(find.text('PDF (.pdf)'), findsOneWidget);
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('orders can show active exceptions outside the selected period', (
    tester,
  ) async {
    final router = await _openPortal(tester, const Size(1440, 960));
    router.go('/business/orders?period=today');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đơn cần xử lý'));
    await tester.pumpAndSettle();
    expect(find.text('GH-10647'), findsNothing);
    expect(find.text('GH-10646'), findsOneWidget);
    expect(find.text('Quá giờ giao dự kiến'), findsOneWidget);
    expect(find.text('Đang hoàn hàng'), findsOneWidget);
    await tester.tap(find.text('Tất cả đơn'));
    await tester.pumpAndSettle();
    expect(find.text('GH-10647'), findsOneWidget);
    expect(find.text('GH-10646'), findsNothing);
  });

  testWidgets('a tracking code finds an old order while viewing exceptions', (
    tester,
  ) async {
    final fixture = _PortalFixture(oldOrderOnly: true);
    final router = await _openPortal(
      tester,
      const Size(1440, 960),
      fixture: fixture,
    );
    router.go('/business/orders?period=today');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đơn cần xử lý'));
    await tester.pumpAndSettle();
    expect(find.text('GH-10647'), findsNothing);

    final search = find.byKey(const ValueKey('business-orders-search'));
    await tester.enterText(search, 'GH-10647');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InkWell, 'GH-10647'), findsOneWidget);
    expect(find.text('GH-10645'), findsNothing);
    final input = find.descendant(
      of: search,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);

    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    expect(find.text('GH-10647'), findsNothing);
    expect(find.text('GH-10645'), findsOneWidget);
  });

  testWidgets(
    'a GH-105 prefix with an ellipsis opens the owner personal order',
    (tester) async {
      final fixture = _PortalFixture(personalOrder: _personalOrder);
      final router = await _openPortal(
        tester,
        const Size(1440, 960),
        fixture: fixture,
      );
      final header = find.byKey(const ValueKey('business-search'));
      await tester.enterText(header, 'GH-105..');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.textContaining('Đơn cá nhân ·'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'GH-10534').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Đơn cá nhân'), findsOneWidget);
      expect(find.text('Đối soát đơn'), findsNothing);
      expect(find.text('Ví GiaoHang'), findsOneWidget);

      router.go('/business/orders?period=today');
      await tester.pumpAndSettle();
      expect(find.text('GH-10534'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('business-orders-search')),
        'GH-105',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InkWell, 'GH-10534'), findsOneWidget);
    },
  );

  testWidgets('pending COD expands to its orders and opens order details', (
    tester,
  ) async {
    final router = await _openPortal(tester, const Size(1440, 960));
    router.go('/business/finance');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chờ ghi có'));
    await tester.pumpAndSettle();
    expect(find.text('Đơn chờ ghi có COD'), findsOneWidget);
    expect(find.text('1 đơn · 50.000 đ'), findsOneWidget);
    final pending = find.byKey(const ValueKey('business-pending-cod-records'));
    final order = find.descendant(of: pending, matching: find.text('GH-10647'));
    await tester.tap(order);
    await tester.pumpAndSettle();
    expect(find.text('Đối soát đơn'), findsOneWidget);
  });

  testWidgets(
    'business wallet refreshes only after its payOS top-up is credited',
    (tester) async {
      final fixture = _PortalFixture();
      final router = await _openPortal(
        tester,
        const Size(390, 844),
        fixture: fixture,
      );
      router.go('/business/finance');
      await tester.pumpAndSettle();
      expect(find.text('620.000 đ'), findsOneWidget);
      await tester.tap(find.text('Nạp tiền qua payOS'));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Tiếp tục với payOS');
      await tester.enterText(
        find.byKey(const ValueKey('business-topup-amount')),
        '1.000',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tester.enterText(
        find.byKey(const ValueKey('business-topup-amount')),
        '100.000',
      );
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(fixture.topupAmount, 100000);
      expect(find.text('Mở trang thanh toán'), findsOneWidget);
      expect(find.text('620.000 đ'), findsOneWidget);
      fixture.topupPaid = true;
      await tester.tap(find.text('Kiểm tra giao dịch'));
      await tester.pumpAndSettle();
      expect(find.text('Đã ghi có vào ví doanh nghiệp.'), findsOneWidget);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('720.000 đ'), findsOneWidget);
    },
  );

  testWidgets(
    'order filters anchor their menu and support keyboard selection',
    (tester) async {
      final router = await _openPortal(tester, const Size(390, 844));
      router.go('/business/orders');
      await tester.pumpAndSettle();
      final selector = find.byKey(const ValueKey('business-order-search-mode'));
      final button = find.descendant(
        of: selector,
        matching: find.byType(OutlinedButton),
      );
      final buttonBounds = tester.getRect(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final first = find.widgetWithText(MenuItemButton, 'Mã vận đơn');
      expect(first, findsOneWidget);
      final firstBounds = tester.getRect(first);
      expect(firstBounds.left, closeTo(buttonBounds.left + 5, 2));
      expect(
        firstBounds.top > buttonBounds.bottom ||
            firstBounds.bottom < buttonBounds.top,
        isTrue,
      );
      expect(
        find.descendant(of: first, matching: find.byIcon(Icons.check_rounded)),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(first, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: button, matching: find.text('Tên người nhận')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(1440, 900), const Size(390, 740)]) {
    testWidgets('compact Vietnamese date picker at ${size.width}', (
      tester,
    ) async {
      final router = await _openPortal(tester, size);
      router.go('/business/orders?period=today');
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('business-custom-date-range')),
      );
      await tester.pumpAndSettle();
      final dialog = find.byType(DateRangePickerDialog);
      expect(dialog, findsOneWidget);
      final bounds = tester.getSize(
        find.descendant(of: dialog, matching: find.byType(Scaffold)),
      );
      expect(bounds.width, lessThanOrEqualTo(540));
      expect(bounds.width, lessThan(size.width));
      expect(bounds.height, lessThan(size.height));
      final localization = MaterialLocalizations.of(tester.element(dialog));
      expect(Localizations.localeOf(tester.element(dialog)).languageCode, 'vi');
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip(localization.inputDateModeButtonLabel));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: dialog,
        matching: find.byType(TextField),
      );
      expect(fields, findsNWidgets(2));
      final today = VietnamTime.dateOnly(VietnamTime.now());
      final previous = DateTime(today.year, today.month, today.day - 1);
      await tester.enterText(
        fields.first,
        localization.formatCompactDate(previous),
      );
      await tester.enterText(
        fields.last,
        localization.formatCompactDate(today),
      );
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.textContaining(' – '), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<GoRouter> _openPortal(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
  String? customerAccountLocation,
  _PortalFixture? fixture,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final data = fixture ?? _PortalFixture();
  final router = GoRouter(
    initialLocation: businessHomePath,
    routes: [
      businessRoutes(
        ownerId: () => _owner,
        signOut: () async {},
        repository: () => data,
        reports: data,
        customerAccountLocation: customerAccountLocation,
      ),
      if (customerAccountLocation != null)
        GoRoute(
          path: '/customer-home',
          builder: (_, _) => const Scaffold(body: Text('Trang tài khoản')),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

const _owner = '99778237-0525-4782-b028-d778dd130e20';
const _order = {
  'id': 'a3db7796-6333-40df-ac31-31e2dd4debf6',
  'tracking_code': 'GH-10647',
  'creator_name': 'Minh Anh',
  'created_by_user_id': _owner,
  'created_at': '2026-12-06T01:47:00Z',
  'status': 'returned',
  'delivery_fee': 50000,
  'customer_platform_fee_amount': 2500,
  'cod_collection_amount': 50000,
  'payment_method': 'wallet',
  'pickup_address': '21 Đường số 4, phường Tân An, Thành phố Hồ Chí Minh',
  'delivery_address': '56 Đường số 8, phường Chánh Hiệp, Thành phố Hồ Chí Minh',
  'recipient_name': 'Mai Vi',
  'recipient_phone': '0912345678',
};

final _personalOrder = {
  ..._order,
  'id': '32f491b6-df01-46df-b442-51e6fb58d54a',
  'tracking_code': 'GH-10534',
  'business_owner_id': null,
};

class _PortalFixture implements BusinessRepository, BusinessReportRepository {
  _PortalFixture({
    this.oldOrderOnly = false,
    this.personalOrder,
    this.reportTotals = const {},
    this.returnedReport = false,
  });

  final bool oldOrderOnly;
  final BusinessRow? personalOrder;
  final Map<String, BusinessMoney> reportTotals;
  final bool returnedReport;
  final reportFetches = <DateTimeRange>[];
  int? topupAmount;
  bool topupPaid = false;
  final List<BusinessRow> _tickets = [];
  final _members = <BusinessMembership>[
    const BusinessMembership(
      id: 'invite',
      email: 'moi@example.com',
      status: 'pending',
    ),
  ];

  @override
  Future<BusinessWorkspace> workspace() async => BusinessWorkspace(
    ownerId: _owner,
    isOwner: true,
    members: List.of(_members),
  );

  @override
  Future<void> invite(String email) async => _members.add(
    BusinessMembership(id: email, email: email, status: 'pending'),
  );

  @override
  Future<void> revoke(String membershipId) async {}

  @override
  Future<BusinessOrderCounts> orderCounts(DateTimeRange range) async => (
    total: 24,
    byPhase: {
      BusinessOrderPhase.open: 8,
      BusinessOrderPhase.delivered: 14,
      BusinessOrderPhase.returns: 2,
      BusinessOrderPhase.cancelled: 0,
    },
  );

  @override
  Future<BusinessMoney> money(DateTimeRange range) async =>
      (cost: 1245000, cod: 8450000);

  @override
  Future<List<BusinessOrderSample>> orderSamples(DateTimeRange range) async => [
    BusinessOrderSample(
      createdAt: businessReportBoundary(
        range.start,
      ).add(const Duration(hours: 10)),
      status: 'returned',
      creatorId: _owner,
    ),
  ];

  @override
  Future<BusinessFinanceSnapshot> financeSnapshot(DateTimeRange range) async {
    final key = range.start.toIso8601String().split('T').first;
    final totals = reportTotals[key] ?? (cost: 1245000, cod: 8450000);
    return BusinessFinanceSnapshot([
      BusinessReportOrder(
        id: _order['id'] as String,
        code: _order['tracking_code'] as String,
        status: returnedReport ? 'returned' : 'delivered',
        payer: 'sender',
        paymentStatus: 'paid',
        eventAt: businessReportBoundary(
          range.start,
        ).add(const Duration(hours: 10)),
        cod: totals.cod,
        deliveryFee: returnedReport ? 15000 : totals.cost,
        platformFee: returnedReport ? 450 : 0,
        returnCharge: 0,
      ),
    ]);
  }

  @override
  Future<BusinessRow?> order(String id) async => id == _order['id']
      ? _order
      : id == personalOrder?['id']
      ? personalOrder
      : null;

  @override
  Future<BusinessOrderMapData?> orderMap(String id) async {
    final owned = await order(id);
    if (owned == null) return null;
    return (order: owned, returnStop: null, driver: null);
  }

  @override
  Future<BusinessPage> orders(
    DateTimeRange? range, {
    BusinessOrderPhase? phase,
    String? actor,
    String? tracking,
    String? recipientName,
    String? recipientPhone,
    DateTime? attentionAt,
    int offset = 0,
  }) async => attentionAt != null
      ? (
          rows: [
            {
              ..._order,
              'tracking_code': 'GH-10646',
              'status': 'delivering',
              'estimated_delivery_at': '2026-01-01T08:00:00Z',
            },
            {..._order, 'tracking_code': 'GH-10645', 'status': 'returning'},
          ],
          hasMore: false,
        )
      : range == null &&
            personalOrder != null &&
            (personalOrder!['tracking_code'] as String).contains(tracking ?? '')
      ? (rows: [personalOrder!], hasMore: false)
      : (
          rows:
              (!oldOrderOnly || range == null) &&
                  (_order['tracking_code'] as String).contains(
                    tracking ?? '',
                  ) &&
                  (_order['recipient_name'] as String).toLowerCase().contains(
                    recipientName?.toLowerCase() ?? '',
                  ) &&
                  (_order['recipient_phone'] as String).contains(
                    recipientPhone ?? '',
                  )
              ? <BusinessRow>[_order]
              : const <BusinessRow>[],
          hasMore: false,
        );

  @override
  Future<BusinessOrderRecords> orderRecords(String id) async => (
    timeline: <BusinessRow>[
      {
        'status': 'returned',
        'title': 'Tài xế đã bàn giao',
        'created_at': _order['created_at'],
      },
    ],
    proofs: const <BusinessRow>[],
    tickets: List.of(_tickets),
  );

  @override
  Future<String> proofUrl(String path) async => path;

  @override
  Future<void> requestSupport(
    String id, {
    required String subject,
    required String message,
  }) async {
    _tickets.add({
      'subject': subject,
      'status': 'open',
      'created_at': _order['created_at'],
    });
  }

  @override
  Future<BusinessRow?> memberProfile(String membershipId) async => {
    'events': [
      {
        'event_type': 'membership_invite',
        'actor_name': 'Minh Anh',
        'created_at': _order['created_at'],
      },
    ],
  };

  @override
  Future<Map<String, BusinessReportAttributes>> reportAttributes(
    Set<String> orderIds,
  ) async => {
    for (final id in orderIds)
      id: (creatorId: _owner, status: 'delivered', paymentMethod: 'wallet'),
  };

  @override
  Future<BusinessSettlement> settlement(
    BusinessFinanceSnapshot snapshot,
  ) async => BusinessSettlement(
    credited: 8400000,
    pendingOrders: [(order: snapshot.orders.single, credited: 8400000)],
  );

  @override
  Future<int> walletBalance() async => 620000 + (topupPaid ? topupAmount! : 0);

  @override
  Future<BusinessWalletLimits> walletLimits() async =>
      (minimum: 5000, maximum: 10000000);

  @override
  Future<BusinessWalletCheckout> createWalletTopup(int amount) async {
    topupAmount = amount;
    return (
      amount: amount,
      reference: '1700000001',
      url: Uri.parse('https://pay.payos.vn/web/fixture'),
      expiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
  }

  @override
  Future<bool> walletTopupCompleted(String reference) async => topupPaid;

  @override
  Future<BusinessPage> financeRecords(
    BusinessActivity kind,
    DateTimeRange range, {
    String? query,
    String? type,
    String? orderId,
    int offset = 0,
  }) async {
    if (oldOrderOnly && range.end.difference(range.start).inDays < 300) {
      return (rows: <BusinessRow>[], hasMore: false);
    }
    return switch (query) {
      'wallet refund' => activity(kind, range, offset: 1),
      'doi chung' => (rows: <BusinessRow>[], hasMore: false),
      _ => activity(kind, range, offset: offset),
    };
  }

  @override
  Future<BusinessPage> activity(
    BusinessActivity kind,
    DateTimeRange range, {
    int offset = 0,
  }) async => (
    rows: switch (kind) {
      BusinessActivity.orders =>
        oldOrderOnly ? <BusinessRow>[] : <BusinessRow>[_order],
      BusinessActivity.transactions when offset == 0 => <BusinessRow>[
        {
          'id': 'wallet-payment',
          'order_id': _order['id'],
          'tracking_code': _order['tracking_code'],
          'created_at': _order['created_at'],
          'transaction_type': 'delivery_fee_payment',
          'available_delta': -50000,
          'metadata': {'balance_before': 100000, 'balance_after': 50000},
        },
      ],
      BusinessActivity.transactions => <BusinessRow>[
        {
          'id': 'wallet-refund',
          'tracking_code': _order['tracking_code'],
          'created_at': _order['created_at'],
          'transaction_type': 'delivery_fee_refund',
          'available_delta': 50000,
        },
      ],
      BusinessActivity.audit => <BusinessRow>[],
    },
    hasMore: kind == BusinessActivity.transactions && offset == 0,
  );

  @override
  Future<BusinessReport> fetch(
    String customerId,
    DateTime start,
    DateTime end,
  ) async {
    reportFetches.add(DateTimeRange(start: start, end: end));
    return BusinessReport(
      customerId: customerId,
      name: 'Doanh nghiệp mẫu',
      address: 'Hồ Chí Minh',
      start: businessReportBoundary(start),
      end: businessReportBoundary(end),
      generatedAt: DateTime.utc(2026, 12, 6),
      orders: await financeSnapshot(
        DateTimeRange(start: start, end: end),
      ).then((snapshot) => snapshot.orders),
      movements: [
        if (returnedReport)
          for (final (index, amount) in [-15450, 15450, -15450].indexed)
            BusinessReportMovement(
              id: 'wallet-$index',
              orderId: _order['id'] as String,
              code: _order['tracking_code'] as String,
              kind: amount < 0 ? 'delivery_fee_payment' : 'delivery_fee_refund',
              amount: amount,
              eventAt: businessReportBoundary(
                start,
              ).add(Duration(minutes: index)),
            ),
        BusinessReportMovement(
          id: 'wallet-refund',
          orderId: _order['id'] as String,
          code: _order['tracking_code'] as String,
          kind: 'delivery_fee_refund',
          amount: returnedReport ? 450 : 50000,
          eventAt: businessReportBoundary(start).add(const Duration(hours: 10)),
        ),
      ],
    );
  }
}
