import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/customer/screens/account/providers/customer_account_providers.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/dialogs/sender_contact_editor.dart';
import 'helpers/customer_account_fixtures.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeCustomerAccountRepository repo,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        customerAccountRepositoryProvider.overrideWithValue(repo),
        customerProfileProvider('actor-1').overrideWith((_) => repo.load()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => Column(
              children: [
                const TextField(key: Key('order-draft')),
                Text(
                  ref
                          .watch(customerProfileProvider('actor-1'))
                          .valueOrNull
                          ?.phone ??
                      '',
                ),
                TextButton(
                  onPressed: () => showSenderContactEditor(
                    context,
                    userId: 'actor-1',
                    name: 'Nhân viên',
                    phone: '',
                  ),
                  child: const Text('Edit sender'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('order-draft')),
    'Kiện hàng đã nhập',
  );
  await tester.tap(find.text('Edit sender'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadCustomerAccountTestFonts);
  testWidgets(
    'short viewport and keyboard allow cancelling without changing order',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = FakeCustomerAccountRepository();
      await _pump(tester, repo);
      await tester.ensureVisible(find.text(SenderContactEditorText.cancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(SenderContactEditorText.cancel));
      await tester.pumpAndSettle();
      expect(repo.saves, 0);
      expect(find.text('Kiện hàng đã nhập'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('save updates account contact and preserves order draft', (
    tester,
  ) async {
    final repo = FakeCustomerAccountRepository();
    await _pump(tester, repo);
    await tester.enterText(find.byType(TextFormField).last, '0912345678');
    await tester.tap(find.text(SenderContactEditorText.save));
    await tester.pumpAndSettle();
    expect(repo.saves, 1);
    expect(find.text('0912345678'), findsOneWidget);
    expect(find.text('Kiện hàng đã nhập'), findsOneWidget);
    expect(find.text(SenderContactEditorText.title), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });
  testWidgets(
    'invalid phone is rejected and failed save keeps draft for retry',
    (tester) async {
      final repo = FakeCustomerAccountRepository()..fail = true;
      await _pump(tester, repo);
      await tester.enterText(find.byType(TextFormField).last, '123');
      await tester.tap(find.text(SenderContactEditorText.save));
      await tester.pumpAndSettle();
      expect(repo.saves, 0);
      await tester.enterText(find.byType(TextFormField).last, '0912345678');
      await tester.tap(find.text(SenderContactEditorText.save));
      await tester.pumpAndSettle();
      expect(find.text(SenderContactEditorText.title), findsOneWidget);
      expect(find.text('0912345678'), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.text(SenderContactEditorText.save));
      await tester.pumpAndSettle();
      expect(repo.saves, 2);
      expect(find.text(SenderContactEditorText.title), findsNothing);
    },
  );
  testWidgets('pending save disables duplicate submissions and cancel', (
    tester,
  ) async {
    final pending = Completer<void>();
    final repo = FakeCustomerAccountRepository()..onSave = () => pending.future;
    await _pump(tester, repo);
    await tester.enterText(find.byType(TextFormField).last, '0912345678');
    await tester.tap(find.text(SenderContactEditorText.save));
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, SenderContactEditorText.cancel),
          )
          .onPressed,
      isNull,
    );
    pending.complete();
    await tester.pumpAndSettle();
    expect(repo.saves, 1);
  });
}
