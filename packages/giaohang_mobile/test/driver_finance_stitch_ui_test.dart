import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/models/driver_wallet.dart';
import 'package:giaohang_mobile/features/driver/screens/earnings/widgets/driver_wallet_content.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_stitch_style.dart';
import 'helpers/utraffic_capture_fonts.dart';

List<DriverWalletTransaction> _history() {
  final amounts = [125000, 180000, 95000, 160000, 100000, 42000, 68000];
  final days = [16, 17, 18, 19, 20, 20, 21];
  final income = [
    for (var index = 0; index < amounts.length; index++)
      DriverWalletTransaction(
        id: 'income-$index',
        type: index.isEven ? 'cod_settlement' : 'prepaid_earning',
        status: 'completed',
        amount: amounts[index],
        availableDelta: amounts[index],
        heldDelta: 0,
        createdAt: DateTime.utc(2026, 11, days[index], 7, 32),
      ),
  ];
  return [
    ...income,
    DriverWalletTransaction(
      id: 'pending',
      type: 'vnpay_topup',
      status: 'pending',
      amount: 200000,
      availableDelta: 0,
      heldDelta: 0,
      createdAt: DateTime.utc(2026, 11, 21, 8, 35),
    ),
    DriverWalletTransaction(
      id: 'fee',
      type: 'platform_fee_capture',
      status: 'completed',
      amount: 3400,
      availableDelta: -3400,
      heldDelta: 0,
      createdAt: DateTime.utc(2026, 11, 21, 7, 32),
    ),
    DriverWalletTransaction(
      id: 'advance',
      type: 'cod_advance_capture',
      status: 'completed',
      amount: 150000,
      availableDelta: -150000,
      heldDelta: 0,
      createdAt: DateTime.utc(2026, 11, 21, 6, 5),
    ),
    DriverWalletTransaction(
      id: 'topup',
      type: 'vnpay_topup',
      status: 'completed',
      amount: 500000,
      availableDelta: 500000,
      heldDelta: 0,
      createdAt: DateTime.utc(2026, 11, 21, 3, 15),
    ),
  ];
}

void main() {
  setUpAll(prepareUtrafficCaptureFonts);
  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.6),
    (const Size(844, 390), 1.6),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets(
      'finance preserves money, periods and chart geometry at $size x$scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        var topups = 0;
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                backgroundColor: DriverStitchStyle.background,
                body: DriverWalletContent(
                  summary: const DriverWalletSummary(
                    availableBalance: 1250000,
                    heldBalance: 300000,
                    todayIncome: 68000,
                  ),
                  transactions: _history(),
                  onTopUp: () => topups++,
                  now: DateTime.utc(2026, 11, 21, 8, 42),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1.250.000đ'), findsOneWidget);
        expect(find.text('Tiền đang giữ'), findsOneWidget);
        expect(find.text('300.000đ'), findsOneWidget);
        expect(tester.takeException(), isNull);
        if (size.width == 390) {
          await _capture(tester, key, 'flutter_vi_driver.png');
        }
        await tester.ensureVisible(find.text('Nạp tiền'));
        await tester.tap(find.text('Nạp tiền'));
        expect(topups, 1);
        final withdraw = find.ancestor(
          of: find.text('Rút tiền'),
          matching: find.byWidgetPredicate(
            (widget) => widget is OutlinedButton,
          ),
        );
        expect(tester.widget<OutlinedButton>(withdraw).onPressed, isNull);
        await tester.ensureVisible(find.text('Thu nhập'));
        await tester.tap(find.text('Thu nhập'));
        await tester.pumpAndSettle();
        expect(find.text('770.000đ'), findsOneWidget);
        expect(find.text('7 khoản'), findsOneWidget);
        expect(find.text('Nạp ví'), findsNothing);
        expect(tester.takeException(), isNull);
        expect(
          tester
              .getSize(find.byKey(const ValueKey('driver-income-bar-1')))
              .height,
          120,
        );
        expect(
          tester
              .getSize(find.byKey(const ValueKey('driver-income-bar-3')))
              .height,
          closeTo(120 * 160 / 180, .01),
        );
        expect(
          tester
              .getSize(find.byKey(const ValueKey('driver-income-bar-6')))
              .height,
          0,
        );
        final next = find
            .ancestor(
              of: find.byTooltip('Kỳ sau'),
              matching: find.byWidgetPredicate(
                (widget) => widget is IconButton,
              ),
            )
            .first;
        expect(tester.widget<IconButton>(next).onPressed, isNull);
        if (size.width == 390) {
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pump();
          await _capture(tester, key, 'flutter_thu_nhap_driver.png');
        }
        await tester.tap(find.byTooltip('Kỳ trước'));
        await tester.pumpAndSettle();
        expect(find.text('0đ'), findsOneWidget);
        expect(tester.widget<IconButton>(next).onPressed, isNotNull);
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('770.000đ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final picture = await boundary.toImage(pixelRatio: 2);
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    final file = File('../../.tmp/driver_finance_stitch/$name');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}
