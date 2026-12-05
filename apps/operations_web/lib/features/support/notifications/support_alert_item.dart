import '../../risk_reports/models/risk_report.dart';
import '../models/support_ticket.dart';

enum SupportAlertKind { ticket, riskReport }

class SupportAlertItem {
  const SupportAlertItem._({
    required this.key,
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    required this.updatedAt,
    this.ticket,
    this.riskReport,
  });

  factory SupportAlertItem.ticket(SupportTicket ticket) => SupportAlertItem._(
    key: 'ticket:${ticket.id}',
    id: ticket.id,
    kind: SupportAlertKind.ticket,
    title: ticket.subject,
    subtitle: ticket.message,
    createdAt: ticket.createdAt,
    updatedAt: ticket.updatedAt,
    ticket: ticket,
  );

  factory SupportAlertItem.riskReport(RiskReport report) => SupportAlertItem._(
    key: 'risk:${report.id}',
    id: report.id,
    kind: SupportAlertKind.riskReport,
    title: report.title,
    subtitle: report.description,
    createdAt: report.createdAt,
    updatedAt: report.updatedAt,
    riskReport: report,
  );

  final String key;
  final String id;
  final SupportAlertKind kind;
  final String title;
  final String subtitle;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SupportTicket? ticket;
  final RiskReport? riskReport;

  bool get isRisk => kind == SupportAlertKind.riskReport;
  bool get isMonitoring => ticket?.isMonitoring ?? false;
}
