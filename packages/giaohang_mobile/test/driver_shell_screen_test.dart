import 'dart:io';
import 'dart:ui' as ui;

import 'package:giaohang_mobile/core/models/driver_wallet.dart';
import 'package:giaohang_mobile/core/providers/business_settings_providers.dart';
import 'package:giaohang_mobile/core/providers/driver_wallet_providers.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_drawer.dart';
import 'package:giaohang_mobile/features/driver/screens/driver_shell_screen.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violation_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(() async {
    await prepareUtrafficCaptureFonts();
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
    testWidgets(
      'driver pages open from the drawer without bottom navigation at $size x$textScale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              driverViolationRepositoryProvider.overrideWithValue(
                _DriverViolationRepository(Supabase.instance.client),
              ),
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
              home: const RepaintBoundary(
                key: ValueKey('driver-shell-capture'),
                child: DriverShellScreen(initialTab: 1),
              ),
            ),
          ),
        );
        final toolbar = find.byType(AppBar);
        expect(
          tester
              .widget<Scaffold>(find.byType(Scaffold).first)
              .bottomNavigationBar,
          isNull,
        );

        for (final (label, title, index) in [
          ('FreePick', 'FreePick', 4),
          ('Ví & Thu nhập', 'Ví & Thu nhập', 2),
          ('Tài khoản', 'Tài khoản', 3),
          (
            driverViolationsTitle,
            driverViolationsTitle,
            driverViolationsTabIndex,
          ),
          ('Tổng quan', 'Tổng quan', 0),
          ('Đơn hàng', 'Đơn hàng', 1),
        ]) {
          final openMenu = find.descendant(
            of: toolbar,
            matching: find.byIcon(Icons.menu_rounded),
          );
          await tester.tap(openMenu);
          await tester.pumpAndSettle();
          final drawer = find.byType(DriverDrawer);
          if (size.width == 390 && index == 4) {
            await tester.runAsync(() async {
              final boundary = tester.renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('driver-shell-capture')),
              );
              final capture = await boundary.toImage();
              final bytes = await capture.toByteData(
                format: ui.ImageByteFormat.png,
              );
              capture.dispose();
              final file = File(
                '../../artifacts/driver_drawer_overview_first_390.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
            });
          }
          expect(
            tester.widget<DriverDrawer>(drawer).currentIndex,
            isNot(index),
          );
          final tab = find.descendant(of: drawer, matching: find.text(label));
          await tester.scrollUntilVisible(
            tab.hitTestable(),
            160,
            scrollable: find
                .descendant(of: drawer, matching: find.byType(Scrollable))
                .first,
          );
          final target = find.ancestor(of: tab, matching: find.byType(InkWell));
          expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
          await tester.tap(tab);
          await tester.pumpAndSettle();
          expect(find.byType(Drawer).hitTestable(), findsNothing);
          expect(
            find.descendant(of: toolbar, matching: find.text(title)),
            findsOneWidget,
          );
          if (index == driverViolationsTabIndex) {
            expect(toolbar, findsOneWidget);
            expect(find.text('2 điểm còn hiệu lực'), findsOneWidget);
            expect(find.text('Đơn GH-1042'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

class _DriverViolationRepository extends DriverViolationRepository {
  _DriverViolationRepository(super.client);

  @override
  Future<({List<ViolationRow> items, int points, int total})> fetch({
    String? id,
    int offset = 0,
  }) async => (
    items: [
      {'review_id': 'review-1', 'tracking_code': 'GH-1042', 'active': true},
    ],
    points: 2,
    total: 1,
  );
}
