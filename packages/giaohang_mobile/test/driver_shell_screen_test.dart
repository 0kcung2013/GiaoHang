import 'package:giaohang_mobile/core/models/driver_wallet.dart';
import 'package:giaohang_mobile/core/providers/business_settings_providers.dart';
import 'package:giaohang_mobile/core/providers/driver_wallet_providers.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_tab_bar.dart';
import 'package:giaohang_mobile/features/driver/screens/driver_shell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      anonKey: 'test-anon-key',
    );
  });

  testWidgets('GPS debug action is in the AppBar and does not float', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: DriverShellScreen())),
    );
    await tester.pump();

    final gpsAction = find.byTooltip('Kiểm tra vị trí');
    expect(find.byTooltip('Hỗ trợ'), findsOneWidget);
    expect(gpsAction, findsOneWidget);
    expect(
      find.ancestor(of: gpsAction, matching: find.byType(AppBar)),
      findsOneWidget,
    );
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (size, textScale) in [
    (const Size(320, 568), 1.6),
    (const Size(390, 844), 1.0),
    (const Size(844, 390), 1.6),
  ]) {
    testWidgets('primary driver tabs stay tappable at $size x$textScale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessSettingsProvider.overrideWith(
              (ref) => const Stream.empty(),
            ),
            driverWalletChangesProvider.overrideWith(
              (ref) => const Stream.empty(),
            ),
            driverWalletSummaryProvider.overrideWith(
              (ref) async => const DriverWalletSummary(
                availableBalance: 500000,
                heldBalance: 120000,
                todayIncome: 85000,
              ),
            ),
            driverWalletTransactionsProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const DriverShellScreen(initialTab: 1),
          ),
        ),
      );
      final tabBar = find.byType(DriverTabBar);
      final toolbar = find.byType(AppBar);
      expect(tester.widget<DriverTabBar>(tabBar).currentIndex, 1);
      expect(
        tester.getRect(tabBar).top,
        greaterThan(tester.getRect(toolbar).bottom),
      );

      for (final (label, title, index) in [
        ('Tìm đơn', 'FreePick', 4),
        ('Ví', 'Tài chính', 2),
        ('Tài khoản', 'Tài khoản', 3),
        ('Tổng quan', 'Tổng quan', 0),
        ('Đơn hàng', 'Đơn hàng', 1),
      ]) {
        final tab = find.descendant(of: tabBar, matching: find.text(label));
        final target = find.ancestor(of: tab, matching: find.byType(InkWell));
        expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
        await tester.tap(tab);
        await tester.pump();
        expect(tester.widget<DriverTabBar>(tabBar).currentIndex, index);
        expect(
          find.descendant(of: toolbar, matching: find.text(title)),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
