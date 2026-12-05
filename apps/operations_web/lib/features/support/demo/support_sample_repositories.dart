import 'package:operations_web/features/risk_reports/data/risk_report_repository.dart';
import 'package:operations_web/features/risk_reports/models/risk_message_evidence.dart';
import 'package:operations_web/features/risk_reports/models/risk_report.dart';
import 'package:operations_web/features/support/data/support_ticket_repository.dart';
import '../data/support_order_context_repository.dart';
import 'package:operations_web/features/support/models/support_ticket.dart';
import '../../support_orders/models/support_order.dart';

const supportSampleStaffId = 'demo-staff';
const supportSampleWorkTitle = 'Khách hỏi giờ giao dự kiến';
const supportSampleWorkOrder = 'GH-MAU-001';
const supportSampleIncidentTitle = 'Hàng vượt kích thước xe';
const supportSampleIncidentOrder = 'GH-MAU-002';
const _staffName = 'Linh · CSKH';

class SupportSampleTicketRepository
    implements
        SupportTicketRepository,
        SupportTicketCommandRepository,
        SupportTicketDetailRepository,
        SupportOrderContextRepository,
        SupportTicketConversationRepository {
  final _createdAt = DateTime.now().subtract(const Duration(minutes: 8));
  late SupportTicket _ticket = SupportTicket(
    id: 'demo-work',
    requesterId: 'demo-customer',
    requesterName: 'Nguyễn Minh Anh',
    trackingCode: supportSampleWorkOrder,
    orderId: 'demo-order-1',
    subject: supportSampleWorkTitle,
    message:
        'Mình cần nhận hộp bánh trước 17 giờ. Nhờ CSKH kiểm tra giúp đơn đang ở đâu và khoảng mấy giờ tới ạ.',
    status: SupportTicketStatus.open,
    priority: SupportTicketPriority.normal,
    createdAt: _createdAt,
    updatedAt: _createdAt,
    responseDueAt: _createdAt.add(const Duration(minutes: 18)),
    lastMessageRole: 'customer',
  );
  late final _messages = <CaseMessage>[
    CaseMessage(
      id: 'demo-work-customer-message',
      caseId: _ticket.id,
      senderId: _ticket.requesterId,
      senderName: _ticket.requesterName,
      senderRole: 'customer',
      body: _ticket.message,
      visibility: CaseMessageVisibility.public,
      createdAt: _createdAt,
    ),
  ];

  SupportTicket get ticket => _ticket;

  Future<SupportOrder?> lookupOrder(String trackingCode) async {
    if (trackingCode != supportSampleWorkOrder) return null;
    final context = await fetch(ticket.orderId!);
    return SupportOrder.fromJson(context.order.toJson());
  }

  @override
  Future<SupportOrderContextData> fetch(String orderId) async =>
      SupportOrderContextData(
        order: RiskOrderSummary(
          id: orderId,
          trackingCode: supportSampleWorkOrder,
          status: 'delivering',
          pickupAddress: 'Phường Phú Lợi, Thành phố Hồ Chí Minh',
          deliveryAddress: 'Phường Bình Hòa, Thành phố Hồ Chí Minh',
          customer: const RiskContact(name: 'Nguyễn Minh Anh'),
          driver: const RiskContact(name: 'Trần Quốc An'),
          itemName: 'Hộp bánh',
          deliveryFee: 30000,
          codCollectionAmount: 300000,
          createdAt: _createdAt.subtract(const Duration(minutes: 25)),
          actualPickedUpAt: _createdAt.subtract(const Duration(minutes: 10)),
          estimatedDeliveryAt: _createdAt.add(const Duration(minutes: 27)),
        ),
      );

  @override
  Future<List<SupportTicket>> fetchTickets() async => [_ticket];

  @override
  Future<SupportTicket> fetchTicket(String ticketId) async => _ticket;

  @override
  Stream<void> watchTicket(String ticketId) => const Stream.empty();

  @override
  Future<void> createTicket(SupportTicketDraft draft, String actorId) async {
    throw UnsupportedError('Bản xem trước có một hồ sơ mẫu.');
  }

  @override
  Future<void> acceptTicket(String ticketId) async {
    _ticket = SupportTicket.fromJson({
      ..._ticket.toJson(),
      'assigned_to': supportSampleStaffId,
      'assigned_to_name': _staffName,
      'status': SupportTicketStatus.inProgress.databaseValue,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> takeOverTicket(String ticketId) => acceptTicket(ticketId);

  @override
  Future<void> transitionTicket(
    String ticketId,
    SupportTicketStatus status, {
    String? resolution,
  }) async {
    _ticket = SupportTicket.fromJson({
      ..._ticket.toJson(),
      'status': status.databaseValue,
      'resolution': resolution,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> updateStatus(String ticketId, SupportTicketStatus status) =>
      transitionTicket(ticketId, status);

  @override
  Future<List<CaseMessage>> fetchMessages(String ticketId) async =>
      List.of(_messages);

  @override
  Stream<List<CaseMessage>> watchMessages(String ticketId) =>
      const Stream.empty();

  @override
  Future<void> postMessage(
    String ticketId,
    String body, {
    required CaseMessageVisibility visibility,
  }) async {
    final now = DateTime.now();
    _messages.add(_reply(ticketId, body, visibility, now));
    if (visibility == CaseMessageVisibility.public) {
      _ticket = SupportTicket.fromJson({
        ..._ticket.toJson(),
        'first_response_at': (_ticket.firstResponseAt ?? now).toIso8601String(),
        'last_message_role': 'support',
        'last_message_body': body,
        'updated_at': now.toIso8601String(),
      });
    }
  }
}

class SupportSampleRiskRepository
    implements
        RiskReportRepository,
        RiskCaseConversationRepository,
        RiskInterventionCommandRepository {
  final _createdAt = DateTime.now().subtract(const Duration(minutes: 12));
  late RiskReport report = RiskReport(
    id: 'demo-risk',
    orderId: 'demo-order-2',
    reportedBy: 'demo-driver',
    assignedTo: null,
    reporterRole: RiskReporterRole.driver,
    reporterName: 'Trần Quốc An',
    reporterPhone: '0900000012',
    category: RiskCategory.cargoIssue,
    severity: RiskSeverity.high,
    status: RiskStatus.open,
    title: supportSampleIncidentTitle,
    description:
        'Kiện hàng dài khoảng 1,5 m, không vừa thùng xe máy. Tài xế chưa nhận hàng và đề nghị đổi sang xe phù hợp.',
    resolution: null,
    createdAt: _createdAt,
    updatedAt: _createdAt,
    triageDueAt: _createdAt.add(const Duration(minutes: 22)),
    interventionState: RiskInterventionState.awaitingTriage,
    order: const RiskOrderSummary(
      trackingCode: supportSampleIncidentOrder,
      status: 'picking_up',
      pickupAddress: 'Phường Phú Lợi, Thành phố Hồ Chí Minh',
      deliveryAddress: 'Phường Bình Hòa, Thành phố Hồ Chí Minh',
      driverId: 'demo-driver',
      driver: RiskContact(name: 'Trần Quốc An', phone: '0900000012'),
      customerId: 'demo-sender',
      customer: RiskContact(name: 'Phạm Thu Hà', phone: '0900000013'),
      recipientName: 'Lê Văn Bình',
      recipientPhone: '0900000014',
    ),
  );
  final _messages = <CaseMessage>[];

  @override
  Future<List<RiskReport>> fetchReports() async => [report];

  @override
  Future<void> assignToMe(String reportId) => acceptReport(reportId);

  @override
  Future<void> acceptReport(String reportId) async {
    _update({
      'assigned_to': supportSampleStaffId,
      'assigned_to_name': _staffName,
      'status': RiskStatus.investigating.databaseValue,
    });
  }

  @override
  Future<void> changeStatus(
    String reportId,
    RiskStatus status, {
    String? resolution,
  }) async {
    _update({'status': status.databaseValue, 'resolution': resolution});
  }

  @override
  Future<RiskIntervention> fetchIntervention(String reportId) async =>
      RiskIntervention(
        riskReportId: report.id,
        orderId: report.orderId,
        state: report.interventionState!,
        driverId: report.order.driverId,
        decisionDueAt: report.triageDueAt!,
        instruction: null,
        driverReleasedAt:
            report.interventionState == RiskInterventionState.released
            ? report.updatedAt
            : null,
      );

  @override
  Future<void> holdBeforePickup(String reportId, {String? instruction}) async {
    _update({
      'intervention_state': RiskInterventionState.released.databaseValue,
      'orders': {...report.order.toJson(), 'status': 'confirmed'},
    });
  }

  void _update(Map<String, dynamic> fields) {
    report = RiskReport.fromJson({
      ...report.toJson(),
      ...fields,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<CaseMessage>> fetchCaseMessages(String reportId) async =>
      List.of(_messages);

  @override
  Future<void> postCaseMessage(
    String reportId,
    String body, {
    required CaseMessageVisibility visibility,
  }) async {
    _messages.add(_reply(reportId, body, visibility, DateTime.now()));
  }

  @override
  Future<List<RiskReportEvent>> fetchEvents(String reportId) async => const [];

  @override
  Future<List<RiskReportNote>> fetchNotes(String reportId) async => const [];

  @override
  Future<List<RiskOrderMessage>> fetchOrderMessages(String orderId) async =>
      const [];

  @override
  Future<List<RiskMessageEvidence>> fetchMessageEvidence(
    String reportId,
  ) async => const [];

  @override
  Future<List<RiskMessageEvidence>> attachMessageEvidence(
    String reportId,
    List<String> messageIds,
  ) async => const [];

  @override
  Future<void> createReport(RiskReportDraft draft) async => _unsupported();

  @override
  Future<void> decideOperation(
    String reportId,
    RiskInterventionState decision, {
    String? instruction,
  }) async => _unsupported();

  @override
  Future<void> confirmCustodyResolved(String reportId, {String? note}) async =>
      _unsupported();

  @override
  Future<void> resumeHeldOrder(String reportId) async => _unsupported();

  @override
  Future<void> addInternalNote(String reportId, String body) async =>
      _unsupported();

  Never _unsupported() => throw UnsupportedError('Thao tác ngoài hồ sơ mẫu.');
}

CaseMessage _reply(
  String caseId,
  String body,
  CaseMessageVisibility visibility,
  DateTime now,
) => CaseMessage(
  id: '$caseId-${now.microsecondsSinceEpoch}',
  caseId: caseId,
  senderId: supportSampleStaffId,
  senderName: _staffName,
  senderRole: 'support',
  body: body,
  visibility: visibility,
  createdAt: now,
);
