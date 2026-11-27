import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/support/data/support_ticket_repository.dart';
import 'package:operations_web/features/support/dialogs/support_ticket_detail_dialog.dart';
import 'package:operations_web/features/support/models/support_ticket.dart';
import 'package:operations_web/features/support/screens/support_home_screen.dart';

void main() {
  testWidgets(
    'work overview is the entry point and processing keeps its draft',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _Repository()
        ..update(SupportTicketStatus.inProgress, owner: 'staff');
      addTearDown(repository.changes.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SupportHomeScreen(
            workQueue: true,
            digitalTwin: true,
            repository: repository,
            currentUserId: 'staff',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final overview = find.text('Toàn cảnh công việc');
      final overviewButton = find.text('Toàn cảnh');
      final processButton = find.text('Xử lý hồ sơ');
      final field = find.byKey(const Key('support-case-message-field'));
      const draft = 'Đang kiểm tra hành trình';
      expect(overview, findsOneWidget);
      expect(find.text(repository.ticket.subject), findsNothing);
      await tester.tap(processButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-work-scope')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-queue-mine')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(repository.ticket.subject));
      await tester.pumpAndSettle();
      await tester.enterText(field, draft);
      await tester.tap(overviewButton);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      expect(field, findsNothing);

      tester.view.physicalSize = const Size(540, 700);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      await tester.tap(processButton);
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(tester.widget<TextField>(field).controller!.text, draft);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('work queue coalesces updates and recovers from a stream error', (
    tester,
  ) async {
    final repository = _Repository();
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialReads = repository.queueReads;
    repository.changes
      ..add(null)
      ..add(null)
      ..add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(repository.queueReads, initialReads + 1);

    repository.changes.addError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Gián đoạn đồng bộ'), findsOneWidget);
    expect(find.text(repository.ticket.subject), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Gián đoạn đồng bộ'), findsNothing);
    expect(find.text(repository.ticket.subject), findsOneWidget);
  });

  testWidgets(
    'work queue keeps chat open through acceptance, waiting and reply',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository();
      addTearDown(repository.changes.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SupportHomeScreen(
            workQueue: true,
            repository: repository,
            currentUserId: 'staff',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(repository.ticket.subject));
      await tester.pumpAndSettle();
      final menu = find.byKey(const Key('support-work-case-menu'));
      final scope = find.byKey(const Key('support-work-scope'));
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('accept-support-ticket')));
      await tester.pumpAndSettle();
      final mine = find.byKey(const Key('support-queue-mine'));
      await tester.tap(scope);
      await tester.pumpAndSettle();
      await tester.tap(mine);
      await tester.pumpAndSettle();

      final field = find.byKey(const Key('support-case-message-field'));
      final wait = find.byKey(const Key('support-ticket-wait-action'));
      expect(wait, findsNothing);
      await tester.enterText(field, 'Bạn gửi giúp mình mã vận đơn.');
      await tester.tap(find.byKey(const Key('send-support-case-message')));
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(wait);
      await tester.pumpAndSettle();
      expect(repository.ticket.status, SupportTicketStatus.waitingCustomer);
      await tester.tap(scope);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-queue-waiting')));
      await tester.pumpAndSettle();
      expect(find.text('Chờ người gửi'), findsWidgets);

      await tester.enterText(field, 'Bản nháp đang soạn');
      repository.replyAsRequester();
      await tester.pumpAndSettle();
      expect(find.text('Bản nháp đang soạn'), findsOneWidget);
      expect(find.text('Tiếp tục xử lý'), findsNothing);
      await tester.tap(scope);
      await tester.pumpAndSettle();
      await tester.tap(mine);
      await tester.pumpAndSettle();
      expect(find.text(repository.ticket.subject), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(540, 640);
      await tester.pumpAndSettle();
      expect(find.text('Bản nháp đang soạn'), findsOneWidget);
      await tester.tap(find.text('Về danh sách công việc'));
      await tester.pumpAndSettle();
      expect(find.text(repository.ticket.subject), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('quick reply keeps draft when claim succeeds but send fails', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository()..failSend = true;
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(repository.ticket.subject));
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('support-case-message-field'));
    final send = find.byKey(const Key('send-support-case-message'));
    final title = find.byKey(const Key('support-work-case-title'));
    final details = find.byKey(const Key('support-work-case-context'));
    const draft = 'Mình đang kiểm tra tình trạng đơn.';
    expect(title.hitTestable(), findsOneWidget);
    expect(send.hitTestable(), findsOneWidget);
    expect(find.text('Việc cần làm'), findsNothing);
    expect(find.text('Nhận và gửi'), findsOneWidget);
    await tester.enterText(field, draft);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.text('Việc cần làm'), findsOneWidget);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, draft);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.acceptCalls, 1);
    expect(repository.ticket.assignedTo, 'staff');
    expect(find.text(draft), findsOneWidget);
    expect(find.text('Nhận và gửi'), findsNothing);

    repository.failSend = false;
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.acceptCalls, 1);
    expect(repository.replies, [draft]);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('quick reply never sends if another employee claims first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository()..claimConflict = true;
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(repository.ticket.subject));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('support-case-message-field'));
    await tester.enterText(field, 'Mình đang kiểm tra.');
    await tester.tap(find.byKey(const Key('send-support-case-message')));
    await tester.pumpAndSettle();
    expect(repository.ticket.assignedTo, 'other');
    expect(repository.replies, isEmpty);
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
    expect(field, findsNothing);
  });

  testWidgets('short viewport keeps chat usable at enlarged text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(540, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository()
      ..update(SupportTicketStatus.inProgress, owner: 'staff');
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-case-message-field')), findsOneWidget);
  });

  testWidgets('accept, finish and reopen preserve the open case', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository();
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('accept-support-ticket')));
    await tester.pumpAndSettle();
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
    expect(find.byKey(const Key('support-case-message-field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('finish-support-ticket')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('support-resolution-field')),
      'Đã xác minh và hỗ trợ xong.',
    );
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(repository.ticket.status, SupportTicketStatus.resolved);
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
    expect(find.byKey(const Key('support-case-message-field')), findsNothing);
    await tester.tap(find.text('Mở lại'));
    await tester.pumpAndSettle();
    expect(repository.ticket.status, SupportTicketStatus.inProgress);
    expect(find.byKey(const Key('support-case-message-field')), findsOneWidget);
  });

  testWidgets('remote ownership change disables reply without losing case', (
    tester,
  ) async {
    final repository = _Repository()
      ..update(SupportTicketStatus.inProgress, owner: 'staff');
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    repository.update(SupportTicketStatus.inProgress, owner: 'other');
    repository.changes.add(null);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-case-message-field')), findsNothing);
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
  });
}

class _Repository
    implements
        SupportTicketRepository,
        SupportTicketCommandRepository,
        SupportTicketConversationRepository,
        SupportTicketDetailRepository,
        SupportTicketChangesRepository {
  final changes = StreamController<void>.broadcast();
  final replies = <String>[];
  int queueReads = 0;
  int acceptCalls = 0;
  bool failSend = false;
  bool claimConflict = false;
  SupportTicket ticket = SupportTicket(
    id: 'ticket',
    requesterId: 'customer',
    subject: 'Hỗ trợ giao hàng',
    message: 'Tôi cần hỗ trợ.',
    status: SupportTicketStatus.open,
    priority: SupportTicketPriority.normal,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
  void update(SupportTicketStatus status, {String? owner, String? resolution}) {
    ticket = SupportTicket.fromJson({
      ...ticket.toJson(),
      'status': status.databaseValue,
      'assigned_to': owner ?? ticket.assignedTo,
      'resolution': resolution ?? ticket.resolution,
    });
  }

  void replyAsRequester() {
    ticket = SupportTicket.fromJson({
      ...ticket.toJson(),
      'status': SupportTicketStatus.inProgress.databaseValue,
      'last_message_role': 'customer',
    });
    changes.add(null);
  }

  @override
  Future<SupportTicket> fetchTicket(String id) async => ticket;
  @override
  Stream<void> watchTicket(String id) => changes.stream;
  @override
  Stream<void> watchTicketChanges() => changes.stream;
  @override
  Future<List<SupportTicket>> fetchTickets() async {
    queueReads++;
    return [ticket];
  }

  @override
  Future<void> acceptTicket(String id) async {
    acceptCalls++;
    if (claimConflict) {
      update(SupportTicketStatus.inProgress, owner: 'other');
      throw StateError('Claim conflict');
    }
    update(SupportTicketStatus.inProgress, owner: 'staff');
  }

  @override
  Future<void> takeOverTicket(String id) async {}
  @override
  Future<void> transitionTicket(
    String id,
    SupportTicketStatus status, {
    String? resolution,
  }) async => update(status, resolution: resolution);
  @override
  Future<void> updateStatus(String id, SupportTicketStatus status) async =>
      update(status);
  @override
  Future<void> createTicket(SupportTicketDraft draft, String actorId) async {}
  @override
  Future<List<CaseMessage>> fetchMessages(String id) async => [];
  @override
  Stream<List<CaseMessage>> watchMessages(String id) => const Stream.empty();
  @override
  Future<void> postMessage(
    String id,
    String body, {
    required CaseMessageVisibility visibility,
  }) async {
    if (visibility != CaseMessageVisibility.public) return;
    if (failSend) throw StateError('Send failed');
    replies.add(body);
    ticket = SupportTicket.fromJson({
      ...ticket.toJson(),
      'first_response_at': DateTime(2026).toIso8601String(),
      'last_message_role': 'support',
    });
  }
}
