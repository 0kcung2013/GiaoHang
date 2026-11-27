import 'package:giaohang_mobile/core/models/driver_wallet.dart';
import 'package:giaohang_mobile/features/driver/screens/earnings/widgets/wallet_balance_hero.dart';
import 'package:giaohang_mobile/features/driver/screens/orders/widgets/driver_orders_overview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_design/giaohang_design.dart';

void main() {
  testWidgets('driver orders summary uses a flat white surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DriverOrdersOverview(isAvailable: true, hasActiveOrder: true),
        ),
      ),
    );

    final card = tester.widget<Container>(
      find.byKey(const ValueKey('driver_orders_overview_card')),
    );
    final decoration = card.decoration! as BoxDecoration;

    expect(decoration.color, AppColors.bgCard);
    expect(decoration.gradient, isNull);
    expect(decoration.border, isNotNull);
  });

  testWidgets(
    'wallet separates held money and disables unavailable withdrawals',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WalletBalanceHero(
              summary: DriverWalletSummary(
                availableBalance: 500000,
                heldBalance: 120000,
                todayIncome: 85000,
              ),
              onTopUp: _noop,
            ),
          ),
        ),
      );

      expect(find.text('Số dư khả dụng'), findsOneWidget);
      expect(find.text('500.000đ'), findsOneWidget);
      expect(find.text('Tiền đang giữ'), findsOneWidget);
      expect(find.text('120.000đ'), findsOneWidget);
      final withdraw = find.ancestor(
        of: find.text('Rút tiền'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(withdraw).onPressed, isNull);
      expect(find.text('Chưa hỗ trợ'), findsOneWidget);
    },
  );
}

void _noop() {}
