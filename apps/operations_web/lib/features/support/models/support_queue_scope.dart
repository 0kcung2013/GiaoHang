import 'support_ticket.dart';

enum SupportQueueScope {
  active('Cần xử lý'),
  mine('Tôi phụ trách'),
  needsReply('Cần phản hồi'),
  unassigned('Chưa tiếp nhận'),
  finished('Kết thúc'),
  assignedWork('Tôi cần xử lý'),
  waiting('Đang chờ'),
  automatic('Nhật ký tự động');

  const SupportQueueScope(this.label);
  final String label;

  bool includes(SupportTicket ticket, String actorId) => switch (this) {
    active => ticket.needsSupportAttention,
    mine => ticket.needsSupportAttention && ticket.assignedTo == actorId,
    needsReply => ticket.needsReply,
    unassigned => ticket.needsSupportAttention && ticket.assignedTo == null,
    finished => ticket.status.isClosed && !ticket.isAutomaticMonitoringNotice,
    assignedWork =>
      ticket.needsSupportAttention &&
          ticket.assignedTo == actorId &&
          !_isWaiting(ticket),
    waiting =>
      ticket.needsSupportAttention &&
          ticket.assignedTo == actorId &&
          _isWaiting(ticket),
    automatic => ticket.isAutomaticMonitoringNotice,
  };

  static bool _isWaiting(SupportTicket ticket) =>
      ticket.status == SupportTicketStatus.waitingCustomer ||
      ticket.status == SupportTicketStatus.waitingAdmin;
}
