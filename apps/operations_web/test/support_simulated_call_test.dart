import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:operations_web/features/support/data/support_order_context_repository.dart';
import 'package:operations_web/features/support/data/support_ticket_repository.dart';
import 'package:operations_web/features/support/dialogs/support_simulated_call_dialog.dart';
import 'package:operations_web/features/support/dialogs/support_ticket_detail_dialog.dart';

void main() {
  testWidgets(
    'Simulated call dialog transitions ringing -> connected -> ended and saves internal log',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      String? savedNote;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () => showSupportSimulatedCallDialog(
                    context,
                    target: const SupportCallTarget(
                      name: 'Nguyễn Văn Đạt',
                      phone: '0987654321',
                      roleLabel: 'Tài xế',
                      isDriver: true,
                      orderCode: 'GH-10669',
                    ),
                    canSaveInternalNote: true,
                    ringingDuration: const Duration(milliseconds: 200),
                    onSaveInternalNote: (note) async {
                      savedNote = note;
                    },
                  ),
                  child: const Text('Mở gọi giả lập'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở gọi giả lập'));
      await tester.pump();
      expect(
        find.byKey(const Key('support-simulated-call-dialog')),
        findsOneWidget,
      );
      expect(find.text('Đang đổ chuông...'), findsOneWidget);

      // Tự bắt máy sau thời gian đổ chuông và chạy đồng hồ 2 giây.
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('Đang kết nối'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Đang kết nối · 00:02'), findsOneWidget);

      // Kết thúc cuộc gọi và lưu ghi chú nội bộ.
      await tester.tap(find.byKey(const Key('simulated-call-hangup')));
      await tester.pumpAndSettle();
      expect(find.text('KẾT QUẢ ĐỐI CHIẾU'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('simulated-call-note-field')),
        'Tài xế xác nhận kiện hàng vượt kích thước xe.',
      );
      await tester.tap(find.byKey(const Key('simulated-call-save-note')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('support-simulated-call-dialog')),
        findsNothing,
      );
      expect(savedNote, contains('Nhật ký cuộc gọi đối chiếu (Giả lập)'));
      expect(savedNote, contains('0987654321'));
      expect(savedNote, contains('GH-10669'));
      expect(savedNote, contains('vượt kích thước xe'));
    },
  );

  testWidgets(
    'Công việc detail header and order card trigger simulated call and post internal message',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = _SimulatedCallTicketRepo();
      final ticket = SupportTicket(
        id: 'ticket-1',
        requesterId: 'driver-1',
        requesterRole: 'driver',
        requesterName: 'dat dat',
        requesterPhone: '0909111222',
        orderId: 'order-1',
        trackingCode: 'GH-10669',
        assignedTo: 'staff-1',
        subject: 'Hàng sai kích thước / quá khổ / không vừa xe',
        message: 'sai kích thước',
        status: SupportTicketStatus.inProgress,
        priority: SupportTicketPriority.high,
        createdAt: DateTime.utc(2026, 12, 17, 5, 0),
        updatedAt: DateTime.utc(2026, 12, 17, 5, 5),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupportTicketDetailDialog(
              ticket: ticket,
              currentUserId: 'staff-1',
              isAdmin: false,
              repository: repo,
              embedded: true,
              workQueue: true,
              defaultShowContext: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Nút Gọi trên header mở hộp thoại gọi tài xế.
      expect(
        find.byKey(const Key('work-simulated-call-button')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('work-simulated-call-button')));
      await tester.pump();
      expect(
        find.byKey(const Key('support-simulated-call-dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('simulated-call-connect-now')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('simulated-call-hangup')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('simulated-call-save-note')));
      await tester.pumpAndSettle();

      expect(repo.postedInternal, hasLength(1));
      expect(repo.postedInternal.first, contains('0909111222'));

      // Nút Gọi trên thẻ KHÁCH HÀNG trong đơn mở hộp thoại gọi khách hàng.
      final customerCall = find.byKey(const Key('work-order-call-customer'));
      expect(customerCall, findsOneWidget);
      await tester.tap(customerCall);
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('support-simulated-call-dialog')),
          matching: find.text('0987654321'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('simulated-call-hangup')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

class _SimulatedCallTicketRepo
    implements
        SupportTicketRepository,
        SupportTicketConversationRepository,
        SupportOrderContextRepository {
  final postedInternal = <String>[];

  @override
  Future<List<SupportTicket>> fetchTickets() async => const [];

  @override
  Future<List<CaseMessage>> fetchMessages(String ticketId) async => const [];

  @override
  Stream<List<CaseMessage>> watchMessages(String ticketId) =>
      const Stream.empty();

  @override
  Future<void> postMessage(
    String ticketId,
    String body, {
    required CaseMessageVisibility visibility,
  }) async {
    if (visibility == CaseMessageVisibility.internal) {
      postedInternal.add(body);
    }
  }

  @override
  Future<void> createTicket(SupportTicketDraft draft, String actorId) async {}

  @override
  Future<void> updateStatus(
    String ticketId,
    SupportTicketStatus status,
  ) async {}

  @override
  Future<SupportOrderContextData> fetch(String orderId) async =>
      SupportOrderContextData(
        order: RiskOrderSummary(
          id: orderId,
          trackingCode: 'GH-10669',
          status: 'pending',
          customerId: 'cust-1',
          pickupAddress: 'Điểm lấy A',
          deliveryAddress: 'Điểm giao B',
          deliveryFee: 15000,
          codCollectionAmount: 50000,
          customer: const RiskContact(name: 'Dat65', phone: '0987654321'),
        ),
      );
}
