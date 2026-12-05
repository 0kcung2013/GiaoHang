import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/features/order_help/data/customer_support_ticket_repository.dart';
import 'package:giaohang_mobile/features/order_help/widgets/support_chat/support_chat_sheet.dart';

void main() {
  for (final role in ['customer', 'driver']) {
    testWidgets('$role sees queue position until a staff member receives it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final repository = _Repository();
      addTearDown(repository.tickets.close);
      addTearDown(repository.messages.close);
      final ticket = SupportTicket(
        id: 'ticket-queue',
        requesterId: 'requester',
        requesterRole: role,
        subject: 'Giao hàng chậm',
        message: 'Nhờ kiểm tra đơn này.',
        status: SupportTicketStatus.open,
        priority: SupportTicketPriority.normal,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupportChatSheet(
              requesterId: ticket.requesterId,
              requesterRole: role,
              subject: ticket.subject,
              priority: ticket.priority,
              repository: repository,
              initialTicket: ticket,
              embedded: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      repository.messages.add(const []);
      await tester.pump();
      expect(find.text('Bạn ở hàng đợi thứ 3'), findsOneWidget);
      repository.position = 1;
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(find.text('Đang kết nối với CSKH'), findsOneWidget);
      repository.tickets.add([
        SupportTicket.fromJson({
          ...ticket.toJson(),
          'status': 'in_progress',
          'assigned_to': 'staff',
        }),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('CSKH đang hỗ trợ bạn'), findsOneWidget);
      expect(find.text('Đang kết nối với CSKH'), findsNothing);
      final reads = repository.reads;
      await tester.pump(const Duration(seconds: 12));
      expect(repository.reads, reads);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }
}

class _Repository extends Fake
    implements
        ParticipantSupportTicketRepository,
        ParticipantSupportDetailRepository,
        ParticipantSupportConversationRepository,
        ParticipantSupportQueueRepository {
  final tickets = StreamController<List<SupportTicket>>.broadcast();
  final messages = StreamController<List<CaseMessage>>.broadcast();
  int position = 3;
  int reads = 0;

  @override
  Future<int?> fetchQueuePosition(String ticketId) async {
    reads++;
    return position;
  }

  @override
  Stream<List<SupportTicket>> watchTicket(String ticketId) => tickets.stream;

  @override
  Stream<List<CaseMessage>> watchMessages(String ticketId) => messages.stream;

  @override
  Future<List<CaseMessage>> fetchMessages(String ticketId) async => const [];
}
