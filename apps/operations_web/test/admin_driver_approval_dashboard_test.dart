import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/admin/screens/drivers/models/admin_driver_approval_section.dart';
import 'package:operations_web/features/admin/screens/drivers/widgets/admin_driver_approval_details.dart';
import 'package:operations_web/features/admin/screens/drivers/widgets/admin_driver_approval_selector.dart';

void main() {
  testWidgets(
    'all four models select the matching details on a narrow screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final selected = ValueNotifier(AdminDriverApprovalSection.pending);
      final search = TextEditingController();
      addTearDown(selected.dispose);
      addTearDown(search.dispose);
      await tester.pumpWidget(_dashboard(selected, search));

      expect(find.byType(Image), findsNWidgets(4));
      expect(find.text('2'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '59-X1');

      for (final section in AdminDriverApprovalSection.values.reversed) {
        final trigger = find.text(section.label);
        expect(trigger.hitTestable(), findsOneWidget);
        await tester.tap(trigger);
        await tester.pump();

        expect(selected.value, section);
        expect(find.text(section.detailsTitle), findsOneWidget);
        expect(find.text('Kết quả ${section.id}'), findsOneWidget);
        if (section.driverStatus == null) {
          expect(find.byType(TextField), findsNothing);
        } else {
          expect(find.text('59-X1'), findsOneWidget);
        }
        final fade = _resultTransition(section);
        expect(tester.widget<FadeTransition>(fade).opacity.value, lessThan(1));
        await tester.pumpAndSettle();
        expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
      }

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact models support keyboard selection and reduced motion', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 530));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final selected = ValueNotifier(AdminDriverApprovalSection.pending);
    final search = TextEditingController();
    addTearDown(selected.dispose);
    addTearDown(search.dispose);
    await tester.pumpWidget(
      _dashboard(selected, search, reduceMotion: true, workspaceHeight: 470),
    );
    for (final section in AdminDriverApprovalSection.values) {
      expect(find.text(section.label).hitTestable(), findsOneWidget);
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(selected.value, AdminDriverApprovalSection.approved);
    final fade = _resultTransition(AdminDriverApprovalSection.approved);
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
  });
}

Finder _resultTransition(AdminDriverApprovalSection section) => find.descendant(
  of: find.byType(AdminDriverApprovalDetails),
  matching: find.ancestor(
    of: find.text('Kết quả ${section.id}'),
    matching: find.byType(FadeTransition),
  ),
);

Widget _dashboard(
  ValueNotifier<AdminDriverApprovalSection> selected,
  TextEditingController search, {
  bool reduceMotion = false,
  double workspaceHeight = 720,
}) => MaterialApp(
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: ValueListenableBuilder(
        valueListenable: selected,
        builder: (context, section, _) => Column(
          children: [
            AdminDriverApprovalSelector(
              selected: section,
              pendingChanges: 2,
              workspaceHeight: workspaceHeight,
              onSelected: (value) => selected.value = value,
            ),
            Expanded(
              child: AdminDriverApprovalDetails(
                section: section,
                search: search,
                onSearchChanged: (_) {},
                child: Center(child: Text('Kết quả ${section.id}')),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
