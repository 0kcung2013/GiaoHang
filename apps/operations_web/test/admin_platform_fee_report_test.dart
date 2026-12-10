import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/core/widgets/admin_workspace_scope.dart';
import 'package:operations_web/features/admin/widgets/admin_isometric_selector.dart';
import 'package:operations_web/features/admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import 'package:operations_web/features/support_transactions/models/platform_fee_report.dart';
import 'package:operations_web/features/support_transactions/screens/support_transactions_screen.dart';
import 'package:operations_web/features/support_transactions/widgets/admin_platform_fee_report.dart';

import 'helpers/transaction_test_repository.dart';

void main() {
  testWidgets('Admin opens the report lazily and drills into a fee', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <PlatformFeeFilter>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminWorkspaceScope(
            child: SupportTransactionsScreen(
              admin: true,
              repository: TransactionTestRepository(),
              platformFeeLoader:
                  ({
                    required start,
                    required end,
                    required filter,
                    required offset,
                  }) async {
                    requests.add(filter);
                    expect(
                      DateTime.utc(end.year, end.month, end.day)
                          .difference(
                            DateTime.utc(start.year, start.month, start.day),
                          )
                          .inDays,
                      6,
                    );
                    expect(offset, 0);
                    return _report;
                  },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    await tester.tap(find.text('Phí sàn'));
    await tester.pumpAndSettle();
    expect(requests, [PlatformFeeFilter.all]);
    final selector = find.byType(AdminIsometricSelector);
    expect(selector, findsOneWidget);
    expect(find.byType(LookupChartCard), findsNWidgets(3));
    expect(find.text('2.400đ'), findsNWidgets(2));
    await _showFeeRow(tester);
    expect(find.text('MÃ ĐƠN'), findsOneWidget);
    expect(find.text('PHƯƠNG THỨC TRẢ CƯỚC'), findsOneWidget);
    expect(find.text('Trang 1 / 1'), findsOneWidget);

    final customerTile = find.descendant(
      of: selector,
      matching: find.text('Phí từ khách'),
    );
    await tester.ensureVisible(customerTile);
    await tester.tap(customerTile);
    await tester.pumpAndSettle();
    expect(requests.last, PlatformFeeFilter.customer);
    await _showFeeRow(tester);
    await tester.tap(find.text('GH-FEE-001'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết phí sàn'), findsOneWidget);
    expect(find.text('fee-transaction-id'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Giao dịch'));
    await tester.pumpAndSettle();
    expect(find.text('Nạp tiền & thanh toán'), findsOneWidget);
    await tester.tap(find.text('Phí sàn'));
    await tester.pumpAndSettle();
    expect(requests, [PlatformFeeFilter.all, PlatformFeeFilter.customer]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Fee report fits 320px with large text and can retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: AdminPlatformFeeReport(
            load:
                ({
                  required start,
                  required end,
                  required filter,
                  required offset,
                }) async {
                  if (attempts++ == 0) throw StateError('offline');
                  return _report;
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Không tải được báo cáo phí sàn.'), findsOneWidget);
    await tester.tap(find.byTooltip('Tải lại'));
    await tester.pumpAndSettle();
    await _showFeeRow(tester);
    expect(find.text('MÃ ĐƠN'), findsNothing);
    await tester.tap(find.text('GH-FEE-001'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết phí sàn'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _showFeeRow(WidgetTester tester) async {
  final row = find.text('GH-FEE-001');
  final list = find
      .descendant(
        of: find.byType(AdminPlatformFeeReport),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(row, 200, scrollable: list);
  await tester.pumpAndSettle();
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
}

final _report = PlatformFeeReport(
  customerFee: 900,
  driverFee: 1800,
  refunds: 300,
  outstanding: 500,
  filteredCount: 1,
  rows: [
    PlatformFeeEvent(
      id: 'fee-transaction-id',
      orderId: 'fee-order-id',
      trackingCode: 'GH-FEE-001',
      kind: PlatformFeeFilter.customer,
      eventType: 'customer_platform_fee_capture',
      source: 'driver_wallet',
      paymentMethod: 'cash',
      occurredAt: DateTime.utc(2026, 12, 8),
      amount: 900,
      outstanding: 500,
    ),
  ],
);
