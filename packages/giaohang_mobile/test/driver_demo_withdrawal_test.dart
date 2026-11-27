import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/models/driver_wallet.dart';
import 'package:giaohang_mobile/core/providers/driver_wallet_providers.dart';
import 'package:giaohang_mobile/features/driver/screens/earnings/driver_earnings_screen.dart';
import 'package:giaohang_mobile/features/driver/screens/earnings/utils/driver_finance_strings.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  for (final (size, textScale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.6),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets('demo withdrawal keeps the real wallet at $size x$textScale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            driverWalletSummaryProvider.overrideWith((ref) async {
              return const DriverWalletSummary(
                availableBalance: 1250000,
                heldBalance: 300000,
                todayIncome: 0,
              );
            }),
            driverWalletTransactionsProvider.overrideWith((ref) async => []),
            driverWalletChangesProvider.overrideWith(
              (ref) => const Stream.empty(),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const Scaffold(body: DriverEarningsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final withdraw = find.text(DriverFinanceStrings.withdraw);
      final field = find.byKey(const ValueKey('driver-demo-withdraw-amount'));
      final confirm = find.widgetWithText(
        FilledButton,
        DriverFinanceStrings.demoWithdrawConfirm,
      );
      await tester.ensureVisible(withdraw);
      await tester.tap(withdraw);
      await tester.pumpAndSettle();
      expect(find.text('500.000đ'), findsOneWidget);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(field, '500001');
      await tester.pumpAndSettle();
      expect(
        find.text(DriverFinanceStrings.demoInsufficientBalance),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.tap(find.byTooltip(DriverFinanceStrings.closeCheckout));
      await tester.pumpAndSettle();
      expect(find.text(DriverFinanceStrings.demoHistory), findsNothing);

      await tester.tap(withdraw);
      await tester.pumpAndSettle();
      await tester.enterText(field, '200000');
      await tester.pumpAndSettle();
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      final demoHistory = find.text(DriverFinanceStrings.demoHistory);
      await tester.ensureVisible(demoHistory);
      expect(demoHistory, findsOneWidget);
      expect(find.text('−200.000đ'), findsOneWidget);
      expect(find.text('Số dư demo sau khi rút · 300.000đ'), findsOneWidget);
      expect(find.text('1.250.000đ'), findsOneWidget);
      expect(find.text(DriverFinanceStrings.noTransactions), findsOneWidget);

      await tester.ensureVisible(withdraw);
      await tester.tap(withdraw);
      await tester.pumpAndSettle();
      expect(find.text('300.000đ'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
