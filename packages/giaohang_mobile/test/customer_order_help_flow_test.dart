import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/notifications/widgets/in_app_notification_host.dart';
import 'package:giaohang_mobile/features/order_help/data/customer_support_ticket_repository.dart';
import 'package:giaohang_mobile/features/order_help/widgets/customer_order_help_flow.dart';
import 'package:giaohang_mobile/features/order_help/widgets/customer_order_help_section.dart';
import 'package:giaohang_mobile/features/order_help/widgets/support_chat/support_chat_sheet.dart';
import 'package:giaohang_mobile/features/risk_reports/data/participant_risk_report_query_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/data/risk_report_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/models/participant_risk_report_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

void main() {
  testWidgets('missing delivery opens one high-priority case for the order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final support = _FakeSupportRepository();
    final order = _order.copyWith(
      status: 'delivered',
      actualDeliveredAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CustomerOrderHelpSection(
                order: order,
                compact: true,
                riskRepository: _FakeRiskQueryRepository(),
                supportRepository: support,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final action = find.byKey(const Key('report-recipient-did-not-receive'));
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(SupportChatSheet), findsOneWidget);
    expect(support.created, isEmpty);
    await tester.enterText(
      find.byKey(const Key('support-chat-composer')),
      'Người nhận đã kiểm tra tại cửa và vẫn chưa thấy hàng.',
    );
    await tester.tap(find.byKey(const Key('send-support-chat-message')));
    await tester.pumpAndSettle();

    final draft = support.created.single;
    expect(draft.subject, SupportIssue.recipientDidNotReceive.subject);
    expect(draft.orderId, order.id);
    expect(draft.requesterId, order.customerId);
    expect(draft.priority, SupportTicketPriority.high);
    await tester.tap(find.byTooltip('Đóng cuộc trò chuyện'));
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SupportChatSheet>(find.byType(SupportChatSheet))
          .initialTicket
          ?.id,
      'ticket-123',
    );
    expect(support.created, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('routes a delivery delay to customer support', (tester) async {
    final support = _FakeSupportRepository();
    final riskQuery = _FakeRiskQueryRepository();
    final riskCommand = _FakeRiskCommandRepository();
    await _pump(
      tester,
      support: support,
      riskQuery: riskQuery,
      riskCommand: riskCommand,
    );

    await tester.tap(find.text('Mở trợ giúp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giao hàng chậm'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-chat-sheet')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('support-chat-composer')),
      'Đơn hàng đã đứng yên hơn ba mươi phút.',
    );
    await tester.tap(find.byKey(const Key('send-support-chat-message')));
    await tester.pumpAndSettle();

    expect(support.created, hasLength(1));
    expect(support.created.single.subject, 'Giao hàng chậm');
    expect(riskCommand.submitCalls, 0);
    expect(find.text('Đơn hàng đã đứng yên hơn ba mươi phút.'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng cuộc trò chuyện'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-chat-sheet')), findsNothing);
    expect(
      find.byKey(const Key('support-incoming-message-button')),
      findsNothing,
    );
  });

  testWidgets('routes a safety issue to the risk wizard', (tester) async {
    final support = _FakeSupportRepository();
    final riskQuery = _FakeRiskQueryRepository();
    final riskCommand = _FakeRiskCommandRepository();
    await _pump(
      tester,
      support: support,
      riskQuery: riskQuery,
      riskCommand: riskCommand,
    );

    await tester.tap(find.text('Mở trợ giúp'));
    await tester.pumpAndSettle();
    final safetyOption = find.text('An toàn hoặc đáng ngờ');
    await tester.scrollUntilVisible(
      safetyOption,
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(safetyOption);
    await tester.pumpAndSettle();
    expect(find.text('Thêm thông tin'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      'Khu vực giao hàng đang có dấu hiệu không an toàn.',
    );
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi cho CSKH'));
    await tester.pumpAndSettle();

    expect(support.created, isEmpty);
    expect(riskCommand.submitCalls, 1);
    expect(find.text('Đã gửi thành công'), findsOneWidget);
  });

  testWidgets('opens an existing active risk instead of creating a duplicate', (
    tester,
  ) async {
    final existing = ParticipantRiskReportSummary(
      id: 'existing-report',
      orderId: 'order-1',
      category: RiskCategory.safety,
      status: RiskStatus.investigating,
      title: 'Vấn đề an toàn',
      description: 'Đang được kiểm tra.',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final support = _FakeSupportRepository();
    final riskQuery = _FakeRiskQueryRepository(existing: existing);
    final riskCommand = _FakeRiskCommandRepository();
    await _pump(
      tester,
      support: support,
      riskQuery: riskQuery,
      riskCommand: riskCommand,
    );

    await tester.tap(find.text('Mở trợ giúp'));
    await tester.pumpAndSettle();
    final safetyOption = find.text('An toàn hoặc đáng ngờ');
    await tester.scrollUntilVisible(
      safetyOption,
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(safetyOption);
    await tester.pumpAndSettle();

    expect(find.text('Yêu cầu đang được xử lý'), findsOneWidget);
    expect(riskCommand.submitCalls, 0);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required _FakeSupportRepository support,
  required _FakeRiskQueryRepository riskQuery,
  required _FakeRiskCommandRepository riskCommand,
}) {
  return tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => InAppNotificationHost(child: child!),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showCustomerOrderHelpFlow(
              context,
              order: _order,
              supportRepository: support,
              riskQueryRepository: riskQuery,
              riskCommandRepository: riskCommand,
            ),
            child: const Text('Mở trợ giúp'),
          ),
        ),
      ),
    ),
  );
}

class _FakeSupportRepository implements ParticipantSupportTicketRepository {
  final created = <SupportTicketDraft>[];
  final _tickets = <SupportTicket>[];

  @override
  Future<SupportTicket> create(SupportTicketDraft draft) async {
    created.add(draft);
    final ticket = SupportTicket(
      id: 'ticket-123',
      requesterId: draft.requesterId,
      requesterRole: 'customer',
      orderId: draft.orderId,
      subject: draft.subject,
      message: draft.message,
      status: SupportTicketStatus.open,
      priority: draft.priority,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    _tickets.add(ticket);
    return ticket;
  }

  @override
  Future<List<SupportTicket>> fetchForOrder(String orderId) async =>
      _tickets.where((ticket) => ticket.orderId == orderId).toList();

  @override
  Stream<List<SupportTicket>> watchForOrder(String orderId) =>
      const Stream.empty();
}

class _FakeRiskQueryRepository implements ParticipantRiskReportQueryRepository {
  _FakeRiskQueryRepository({this.existing});

  final ParticipantRiskReportSummary? existing;

  @override
  Future<ParticipantRiskReportSummary?> findActive(
    String orderId,
    RiskCategory category,
  ) async => existing;

  @override
  Future<List<ParticipantRiskReportSummary>> fetchForOrder(
    String orderId,
  ) async => existing == null ? const [] : [existing!];

  @override
  Future<List<RiskReportEvent>> fetchEvents(String reportId) async => const [];

  @override
  Stream<List<ParticipantRiskReportSummary>> watchForOrder(String orderId) =>
      const Stream.empty();
}

class _FakeRiskCommandRepository implements ParticipantRiskReportRepository {
  int submitCalls = 0;

  @override
  Future<RiskReportSubmissionResult> submit(
    ParticipantRiskReportDraft draft, {
    RiskReportProgressCallback? onProgress,
  }) async {
    submitCalls += 1;
    return const RiskReportSubmissionResult(
      reportId: 'risk-123',
      status: RiskStatus.open,
    );
  }
}

final _order = OrderModel(
  id: 'order-1',
  customerId: 'customer-1',
  driverId: 'driver-1',
  status: 'delivering',
  pickupAddress: 'Điểm lấy hàng',
  pickupLat: 10.7,
  pickupLng: 106.6,
  deliveryAddress: 'Điểm giao hàng',
  deliveryLat: 10.8,
  deliveryLng: 106.7,
  createdAt: DateTime(2026),
  trackingCode: 'GH123',
  deliveryFee: 30000,
  serviceType: 'standard',
  paymentMethod: 'cash',
  updatedAt: DateTime(2026),
);
