import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/admin/screens/backup/backup_schedule_dialog.dart';

void main() {
  testWidgets('offers the calendar controls for weekly and monthly backups', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BackupScheduleDialog(
            schedule: {
              'enabled': false,
              'frequency': 'daily',
              'minute_of_day': 120,
              'calendar_day': null,
            },
          ),
        ),
      ),
    );

    expect(find.text('02:00 · Giờ Việt Nam'), findsOneWidget);
    expect(find.text('Thứ trong tuần'), findsNothing);
    await tester.tap(find.text('Hằng ngày'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hằng tuần').last);
    await tester.pumpAndSettle();
    expect(find.text('Thứ trong tuần'), findsOneWidget);
    expect(find.text('Thứ Hai'), findsOneWidget);

    await tester.tap(find.text('Hằng tuần'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hằng tháng').last);
    await tester.pumpAndSettle();
    expect(find.text('Ngày trong tháng'), findsOneWidget);
    expect(
      find.text('Tháng ngắn hơn sẽ chạy vào ngày cuối tháng.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
