import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/features/order_help/models/order_help_option.dart';
import 'package:giaohang_mobile/features/order_help/order_help_strings.dart';
import 'package:giaohang_mobile/features/order_help/widgets/order_help_artwork.dart';
import 'package:giaohang_mobile/features/order_help/widgets/order_help_category_sheet.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  testWidgets(
    'missing and damaged goods have different icons and return the original options',
    (tester) async {
      final cargo = customerOrderHelpOptions.singleWhere(
        (item) => item.category == RiskCategory.cargoIssue,
      );
      expect(
        OrderHelpArtwork.forOption(customerMissingDeliveryOption),
        OrderHelpArtwork.missing,
      );
      expect(OrderHelpArtwork.forOption(cargo), OrderHelpArtwork.cargo);
      for (final option in [customerMissingDeliveryOption, cargo]) {
        final result = await _open(tester, delivered: true);
        final label = find.text(option.shortLabel!);
        await tester.ensureVisible(label);
        await tester.tap(label);
        await tester.pumpAndSettle();
        expect(result(), same(option));
        expect(result()!.priority, SupportTicketPriority.high);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'an active order omits missing delivery and can dismiss without choosing',
    (tester) async {
      final result = await _open(tester, delivered: false);
      expect(
        find.text(customerMissingDeliveryOption.shortLabel!),
        findsNothing,
      );
      await tester.tap(find.byTooltip(OrderHelpStrings.close));
      await tester.pumpAndSettle();
      expect(find.text(OrderHelpStrings.chooseTitle), findsNothing);
      expect(result(), isNull);
    },
  );

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('large text keeps the safety report reachable at $size', (
      tester,
    ) async {
      final result = await _open(
        tester,
        delivered: true,
        size: size,
        scale: 1.6,
      );
      final safety = customerOrderHelpOptions.singleWhere(
        (item) => item.channel == OrderHelpChannel.risk,
      );
      final action = find.text(safety.label);
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(result(), same(safety));
      expect(tester.takeException(), isNull);
    });
  }
}

Future<OrderHelpOption? Function()> _open(
  WidgetTester tester, {
  required bool delivered,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  OrderHelpOption? selected;
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await showOrderHelpCategorySheet(
                context,
                options: [
                  if (delivered) customerMissingDeliveryOption,
                  ...customerOrderHelpOptions,
                ],
              );
            },
            child: const Text(OrderHelpStrings.entryLabel),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text(OrderHelpStrings.entryLabel));
  await tester.pumpAndSettle();
  return () => selected;
}
