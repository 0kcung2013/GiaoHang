import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:operations_web/features/system_announcements/data/system_announcement_repository.dart';
import 'package:operations_web/features/system_announcements/models/system_announcement.dart';
import 'package:operations_web/features/system_announcements/screens/system_announcements_screen.dart';
import 'package:operations_web/features/system_announcements/system_announcement_strings.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('chooses one role, confirms, and reuses the request on retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SystemAnnouncementsScreen(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(SystemAnnouncementStrings.empty), findsOneWidget);
    final sendButton = find.byWidgetPredicate(
      (widget) => widget is FilledButton,
    );
    expect(tester.widget<FilledButton>(sendButton).onPressed, isNull);

    await tester.tap(find.text(SystemAnnouncementStrings.customer));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi cho khách hàng'));
    await tester.pumpAndSettle();
    expect(
      find.text(SystemAnnouncementStrings.requiredSubject),
      findsOneWidget,
    );
    expect(repository.attempts, isEmpty);

    await tester.tap(find.text(SystemAnnouncementStrings.driver));
    await tester.enterText(
      find.byType(TextFormField).first,
      '  Bảo trì bản đồ  ',
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'Máy chủ bảo trì lúc 22:00.',
    );
    await tester.tap(find.text('Gửi cho tài xế'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SystemAnnouncementStrings.cancel));
    await tester.pumpAndSettle();
    expect(repository.attempts, isEmpty);

    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.text('Gửi cho tài xế'));
      await tester.pumpAndSettle();
      expect(find.textContaining('tất cả tài khoản tài xế'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Gửi cho tài xế').last,
      );
      await tester.pumpAndSettle();
      if (attempt == 0) {
        expect(find.text(SystemAnnouncementStrings.sendFailed), findsOneWidget);
      }
    }

    expect(repository.attempts, hasLength(2));
    expect(
      repository.attempts.first.requestId,
      repository.attempts.last.requestId,
    );
    expect(repository.attempts.last.target, AnnouncementTarget.driver);
    expect(repository.attempts.last.title, 'Bảo trì bản đồ');
    expect(find.text('Đã gửi cho 4 tài khoản.'), findsOneWidget);
    expect(find.text('Bảo trì bản đồ'), findsOneWidget);
    await tester.tap(find.text('Bảo trì bản đồ'));
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ bảo trì lúc 22:00.'), findsOneWidget);

    tester.view.physicalSize = const Size(350, 600);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(SystemAnnouncementStrings.compose), findsOneWidget);
    expect(find.text(SystemAnnouncementStrings.history), findsOneWidget);
  });

  testWidgets('quick template fills preview and history search filters items', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository()
      ..history.addAll([
        SystemAnnouncement(
          sequence: 2,
          title: 'Thông báo bảo trì định kỳ',
          body: 'Bảo trì lúc 23:00.',
          target: AnnouncementTarget.driver,
          senderName: 'Admin',
          senderRole: SystemAnnouncementStrings.admin,
          recipientCount: 12,
          createdAt: DateTime.utc(2026, 11, 26),
        ),
        SystemAnnouncement(
          sequence: 1,
          title: 'Khuyến mãi giờ vàng',
          body: 'Ưu đãi cho khách hàng.',
          target: AnnouncementTarget.customer,
          senderName: 'CSKH',
          senderRole: SystemAnnouncementStrings.support,
          recipientCount: 25,
          createdAt: DateTime.utc(2026, 11, 25),
        ),
      ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SystemAnnouncementsScreen(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TRUNG TÂM THÔNG BÁO HỆ THỐNG'), findsOneWidget);
    await tester.tap(find.text('Bảo trì hệ thống'));
    await tester.pumpAndSettle();
    expect(find.text('Gửi cho khách hàng & tài xế'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('announcement-live-preview')),
        matching: find.text('Thông báo bảo trì hệ thống định kỳ'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Gửi cho khách hàng & tài xế'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('tất cả tài khoản khách hàng & tài xế'),
      findsOneWidget,
    );
    await tester.tap(
      find.widgetWithText(FilledButton, 'Gửi cho khách hàng & tài xế').last,
    );
    await tester.pumpAndSettle();
    expect(repository.attempts.last.target, AnnouncementTarget.all);

    await tester.enterText(
      find.byKey(const Key('announcement-history-search')),
      'giờ vàng',
    );
    await tester.pumpAndSettle();
    expect(find.text('Khuyến mãi giờ vàng'), findsOneWidget);
    expect(find.text('Thông báo bảo trì định kỳ'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _Repository implements SystemAnnouncementRepository {
  final attempts = <AnnouncementDraft>[];
  final history = <SystemAnnouncement>[];

  @override
  Future<List<SystemAnnouncement>> list({int? beforeSequence}) async => [
    ...history,
  ];

  @override
  Future<SystemAnnouncement> send(AnnouncementDraft draft) async {
    attempts.add(draft);
    if (attempts.length == 1) throw StateError('network unavailable');
    final item = SystemAnnouncement(
      sequence: 1,
      title: draft.title,
      body: draft.body,
      target: draft.target,
      senderName: 'Minh Anh',
      senderRole: SystemAnnouncementStrings.support,
      recipientCount: 4,
      createdAt: DateTime.utc(2026, 11, 25),
    );
    history.add(item);
    return item;
  }
}
