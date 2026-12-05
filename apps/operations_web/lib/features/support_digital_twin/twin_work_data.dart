import '../support/models/support_ticket.dart';

class TwinWorkData {
  const TwinWorkData({
    required this.tickets,
    required this.syncedAt,
    required this.failed,
  });

  final List<SupportTicket> tickets;
  final DateTime? syncedAt;
  final bool failed;

  bool sameReadAs(TwinWorkData? other) =>
      other != null &&
      identical(tickets, other.tickets) &&
      syncedAt == other.syncedAt &&
      failed == other.failed;

  Map<String, Object?> toJson() => {
    'at': syncedAt?.toUtc().toIso8601String(),
    'failed': failed,
    'tickets': [
      for (final ticket in tickets)
        if (!ticket.isAutomaticMonitoringNotice && ticket.needsSupportAttention)
          {
            'id': ticket.id,
            'orderId': ticket.orderId,
            'code': ticket.trackingCode,
            'subject': ticket.subject,
            'status': ticket.status.name,
            'priority': ticket.priority.index,
            'createdAt': ticket.createdAt.toUtc().toIso8601String(),
            'respondedAt': ticket.firstResponseAt?.toUtc().toIso8601String(),
            'escalatedAt': ticket.escalatedAt?.toUtc().toIso8601String(),
            'dueAt': ticket.responseDueAt?.toUtc().toIso8601String(),
          },
    ],
  };
}
