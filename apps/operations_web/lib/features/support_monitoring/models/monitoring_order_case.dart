import '../../support/models/support_ticket.dart';
import '../../support/utils/support_ticket_ui.dart';

/// Bộ lọc phụ bên trong tab "Cần xử lý".
enum MonitoringInterventionFilter { all, mine, finished }

/// Phân loại sự kiện giám sát để gắn màu ngữ nghĩa và gộp mốc thời gian.
enum MonitoringEventKind {
  lostGpsCustody,
  custodyVerify,
  participantReply,
  notDeparted,
  gpsLostReclaimed,
  reclaimed,
  other,
}

/// Một mốc sự kiện đã gộp (ví dụ cặp ticket Tài xế + Khách hàng sinh từ cùng 1 lần xử lý).
class MonitoringOrderEvent {
  const MonitoringOrderEvent({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.occurredAt,
    required this.needsIntervention,
    required this.isAutomatic,
    required this.isClosed,
    required this.tickets,
  });

  final String id;
  final MonitoringEventKind kind;
  final String title;
  final String detail;
  final DateTime occurredAt;
  final bool needsIntervention;
  final bool isAutomatic;
  final bool isClosed;
  final List<SupportTicket> tickets;

  String get shortBadgeLabel => switch (kind) {
    MonitoringEventKind.lostGpsCustody => 'Mất GPS',
    MonitoringEventKind.custodyVerify => 'Xác minh hành trình',
    MonitoringEventKind.participantReply => 'Có trao đổi',
    MonitoringEventKind.notDeparted => 'Chưa xuất phát',
    MonitoringEventKind.gpsLostReclaimed => 'Mất GPS · Thu hồi',
    MonitoringEventKind.reclaimed => 'Thu hồi tự động',
    MonitoringEventKind.other => 'Giám sát',
  };

  bool get isUrgentKind =>
      kind == MonitoringEventKind.lostGpsCustody ||
      kind == MonitoringEventKind.custodyVerify ||
      kind == MonitoringEventKind.participantReply;

  int get severityRank => switch (kind) {
    MonitoringEventKind.lostGpsCustody => 0,
    MonitoringEventKind.custodyVerify => 1,
    MonitoringEventKind.participantReply => 2,
    MonitoringEventKind.gpsLostReclaimed => 3,
    MonitoringEventKind.notDeparted => 4,
    MonitoringEventKind.reclaimed => 5,
    MonitoringEventKind.other => 6,
  };

  List<String> get partyLabels {
    final labels = <String>[];
    final seen = <String>{};
    for (final ticket in tickets) {
      final role = SupportTicketUi.requesterRoleLabel(ticket.requesterRole);
      final name = ticket.requesterName?.trim();
      final label = name != null && name.isNotEmpty ? '$role: $name' : role;
      if (seen.add('${ticket.requesterRole}:${ticket.requesterId}')) {
        labels.add(label);
      }
    }
    return labels;
  }
}

/// Hồ sơ giám sát gộp theo Đơn hàng (`order_id`) ở tầng UI.
///
/// Các ticket thành phần (Tài xế / Khách hàng / Tài xế cũ) vẫn giữ nguyên trong DB
/// để đảm bảo bảo mật hội thoại riêng biệt theo từng vai trò.
class MonitoringOrderCase {
  MonitoringOrderCase({
    required this.id,
    required this.orderId,
    required this.trackingCode,
    required this.tickets,
    required this.events,
  }) : assert(tickets.isNotEmpty);

  final String id;
  final String? orderId;
  final String? trackingCode;
  final List<SupportTicket> tickets;
  final List<MonitoringOrderEvent> events;

  SupportTicket get primaryTicket => tickets.first;

  MonitoringOrderEvent get primaryEvent {
    final urgent = events.where((e) => e.needsIntervention).toList();
    if (urgent.isNotEmpty) {
      urgent.sort((a, b) {
        final sev = a.severityRank.compareTo(b.severityRank);
        if (sev != 0) return sev;
        return b.occurredAt.compareTo(a.occurredAt);
      });
      return urgent.first;
    }
    return events.first;
  }

  bool get needsIntervention => tickets.any((t) => t.needsSupportAttention);

  /// Chỉ coi là thuần thông báo tự động khi MỌI ticket của đơn đều là thông báo tự động chưa có xử lý CSKH.
  bool get isAutomaticOnly =>
      !needsIntervention && tickets.every((t) => t.isAutomaticMonitoringNotice);

  /// Đơn đã từng có hồ sơ CSKH can thiệp và toàn bộ ca CSKH đó đã đóng.
  bool get hasClosedIntervention =>
      !needsIntervention &&
      tickets.any((t) => !t.isAutomaticMonitoringNotice && t.status.isClosed);

  bool get isAllClosed =>
      hasClosedIntervention ||
      (!needsIntervention &&
          !isAutomaticOnly &&
          tickets.every((t) => t.status.isClosed));

  bool get hasWaitingChannel => tickets.any(
    (t) =>
        t.needsSupportAttention &&
        t.status == SupportTicketStatus.waitingCustomer,
  );

  bool assignedTo(String userId) =>
      userId.isNotEmpty &&
      tickets.any((t) => t.needsSupportAttention && t.assignedTo == userId);

  int get urgentChannelCount =>
      tickets.where((t) => t.needsSupportAttention).length;

  int get distinctEventCount => events.length;

  DateTime get latestUpdatedAt =>
      tickets.map((t) => t.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b);

  DateTime get urgentSince {
    final urgent = tickets.where((t) => t.needsSupportAttention).toList();
    if (urgent.isEmpty) return primaryTicket.createdAt;
    return urgent
        .map((t) => t.createdAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  String get orderLabel {
    final code = trackingCode?.trim();
    if (code != null && code.isNotEmpty) return code;
    final oid = orderId?.trim();
    if (oid != null && oid.isNotEmpty) {
      return '#${SupportTicketUi.shortId(oid)}';
    }
    final requester = primaryTicket.requesterName?.trim();
    if (requester != null && requester.isNotEmpty) return requester;
    return '#${SupportTicketUi.shortId(primaryTicket.id)}';
  }

  String? get driverSummary {
    for (final ticket in tickets) {
      if (ticket.isDriverRequester &&
          (ticket.requesterName?.trim().isNotEmpty ?? false)) {
        return ticket.requesterName!.trim();
      }
    }
    return null;
  }

  String? get customerSummary {
    for (final ticket in tickets) {
      if (!ticket.isDriverRequester &&
          (ticket.requesterName?.trim().isNotEmpty ?? false)) {
        return ticket.requesterName!.trim();
      }
    }
    return null;
  }

  /// Sự cố "Mất GPS khi đang giữ hàng" mới nhất của đơn, nếu có.
  MonitoringOrderEvent? get custodyGpsEvent {
    for (final event in events) {
      if (event.kind == MonitoringEventKind.lostGpsCustody) return event;
    }
    return null;
  }

  /// Kênh Tài xế của sự cố mất GPS khi giữ hàng (nơi lưu kết luận xác minh).
  SupportTicket? get custodyDriverTicket {
    final event = custodyGpsEvent;
    if (event == null) return null;
    for (final ticket in event.tickets) {
      if (ticket.isDriverRequester) return ticket;
    }
    return null;
  }

  /// Kênh Khách dùng để báo tình hình cho vụ mất GPS khi giữ hàng.
  SupportTicket? get custodyCustomerTicket {
    final event = custodyGpsEvent;
    if (event == null) return null;
    for (final ticket in [...event.tickets, ...tickets]) {
      if (!ticket.isDriverRequester) return ticket;
    }
    return null;
  }

  /// Phân loại một ticket giám sát (dùng chung cho chặn kết thúc hồ sơ).
  static MonitoringEventKind classifyTicket(SupportTicket ticket) =>
      _classifyKind(ticket);

  /// Tìm ticket thuộc hồ sơ đơn theo ID.
  SupportTicket? ticketById(String? ticketId) {
    if (ticketId == null || ticketId.isEmpty) return null;
    for (final ticket in tickets) {
      if (ticket.id == ticketId) return ticket;
    }
    return null;
  }

  bool containsTicket(String? ticketId) => ticketById(ticketId) != null;

  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    if ((trackingCode?.toLowerCase().contains(q) ?? false) ||
        (orderId?.toLowerCase().contains(q) ?? false)) {
      return true;
    }
    for (final ticket in tickets) {
      if (ticket.subject.toLowerCase().contains(q) ||
          ticket.message.toLowerCase().contains(q) ||
          (ticket.lastMessageBody?.toLowerCase().contains(q) ?? false) ||
          (ticket.requesterName?.toLowerCase().contains(q) ?? false) ||
          (ticket.requesterPhone?.toLowerCase().contains(q) ?? false)) {
        return true;
      }
    }
    return false;
  }

  bool matchesInterventionFilter(
    MonitoringInterventionFilter filter,
    String currentUserId,
  ) => switch (filter) {
    MonitoringInterventionFilter.all => needsIntervention,
    MonitoringInterventionFilter.mine => assignedTo(currentUserId),
    MonitoringInterventionFilter.finished => isAllClosed,
  };

  /// Nhãn ngắn cho chip chuyển kênh hội thoại trong cùng 1 đơn.
  static String channelChipLabel(
    SupportTicket ticket,
    List<SupportTicket> siblings,
  ) {
    final role = ticket.isDriverRequester ? 'Tài xế' : 'Khách';
    final name = ticket.requesterName?.trim();
    final sameRoleCount = siblings
        .where((item) => item.requesterRole == ticket.requesterRole)
        .length;
    if (name != null && name.isNotEmpty) {
      return '$role · $name';
    }
    if (sameRoleCount > 1) {
      return '$role #${SupportTicketUi.shortId(ticket.id)}';
    }
    return role;
  }

  /// Gộp danh sách ticket giám sát theo `order_id`.
  static List<MonitoringOrderCase> groupTickets(List<SupportTicket> tickets) {
    final grouped = <String, List<SupportTicket>>{};
    for (final ticket in tickets) {
      final oid = ticket.orderId?.trim();
      final key = (oid != null && oid.isNotEmpty) ? oid : 'ticket:${ticket.id}';
      grouped.putIfAbsent(key, () => []).add(ticket);
    }

    final cases = <MonitoringOrderCase>[];
    for (final entry in grouped.entries) {
      final sortedTickets = List<SupportTicket>.of(entry.value)
        ..sort(_compareTicketsWithinOrder);
      final orderId = sortedTickets
          .map((t) => t.orderId?.trim())
          .where((id) => id != null && id.isNotEmpty)
          .firstOrNull;
      final trackingCode = sortedTickets
          .map((t) => t.trackingCode?.trim())
          .where((code) => code != null && code.isNotEmpty)
          .firstOrNull;
      final events = _buildUnifiedEvents(sortedTickets);
      cases.add(
        MonitoringOrderCase(
          id: entry.key,
          orderId: orderId,
          trackingCode: trackingCode,
          tickets: List.unmodifiable(sortedTickets),
          events: List.unmodifiable(events),
        ),
      );
    }

    cases.sort(_compareOrderCases);
    return cases;
  }

  static int _compareTicketsWithinOrder(SupportTicket a, SupportTicket b) {
    final aUrgent = a.needsSupportAttention ? 0 : 1;
    final bUrgent = b.needsSupportAttention ? 0 : 1;
    if (aUrgent != bUrgent) return aUrgent.compareTo(bUrgent);

    final aClosed = a.status.isClosed ? 1 : 0;
    final bClosed = b.status.isClosed ? 1 : 0;
    if (aClosed != bClosed) return aClosed.compareTo(bClosed);

    final aKind = _classifyKind(a);
    final bKind = _classifyKind(b);
    final sev = _severityOf(aKind).compareTo(_severityOf(bKind));
    if (sev != 0) return sev;

    // Ưu tiên kênh tài xế đứng trước khách hàng cùng mức ưu tiên để CSKH xác minh hàng/GPS trước.
    final aRole = a.isDriverRequester ? 0 : 1;
    final bRole = b.isDriverRequester ? 0 : 1;
    if (aRole != bRole) return aRole.compareTo(bRole);

    return b.updatedAt.compareTo(a.updatedAt);
  }

  static int _compareOrderCases(MonitoringOrderCase a, MonitoringOrderCase b) {
    final aUrgent = a.needsIntervention ? 0 : 1;
    final bUrgent = b.needsIntervention ? 0 : 1;
    if (aUrgent != bUrgent) return aUrgent.compareTo(bUrgent);

    if (a.needsIntervention && b.needsIntervention) {
      final sev = a.primaryEvent.severityRank.compareTo(
        b.primaryEvent.severityRank,
      );
      if (sev != 0) return sev;
      // Ca chờ lâu hơn (urgentSince sớm hơn) nổi lên trên cùng.
      return a.urgentSince.compareTo(b.urgentSince);
    }
    return b.latestUpdatedAt.compareTo(a.latestUpdatedAt);
  }

  static List<MonitoringOrderEvent> _buildUnifiedEvents(
    List<SupportTicket> tickets,
  ) {
    // Gộp các cặp ticket (Tài xế + Khách) phát sinh từ cùng 1 sự kiện hệ thống.
    final buckets = <String, List<SupportTicket>>{};
    for (final ticket in tickets) {
      final kind = _classifyKind(ticket);
      final normalizedBody = _normalizeBody(ticket.message);
      final minuteBucket =
          ticket.createdAt.toUtc().millisecondsSinceEpoch ~/ 120000;
      final dedupGroup = _dedupKindKey(kind);
      final key = normalizedBody.isNotEmpty
          ? '$dedupGroup::$normalizedBody'
          : '$dedupGroup::$minuteBucket';
      buckets.putIfAbsent(key, () => []).add(ticket);
    }

    final events = <MonitoringOrderEvent>[];
    for (final entry in buckets.entries) {
      final group = entry.value;
      // Chọn ticket đại diện giàu ngữ nghĩa nhất (ưu tiên ticket tài xế / lostGpsCustody).
      group.sort((a, b) {
        final sev = _severityOf(
          _classifyKind(a),
        ).compareTo(_severityOf(_classifyKind(b)));
        if (sev != 0) return sev;
        final aRole = a.isDriverRequester ? 0 : 1;
        final bRole = b.isDriverRequester ? 0 : 1;
        return aRole.compareTo(bRole);
      });
      final representative = group.first;
      final kind = _classifyKind(representative);
      final occurredAt = group
          .map((t) => t.createdAt)
          .reduce((a, b) => a.isBefore(b) ? a : b);
      final needsIntervention = group.any((t) => t.needsSupportAttention);
      final isAutomatic =
          !needsIntervention && group.any((t) => t.isAutomaticMonitoringNotice);
      final isClosed =
          !needsIntervention &&
          !isAutomatic &&
          group.every((t) => t.status.isClosed);
      final rawDetail = CaseMessageContent.decode(
        representative.message.trim().isNotEmpty
            ? representative.message
            : (representative.lastMessageBody ?? ''),
      ).text.trim();

      events.add(
        MonitoringOrderEvent(
          id: representative.id,
          kind: kind,
          title: _eventTitle(kind, representative),
          detail: rawDetail,
          occurredAt: occurredAt,
          needsIntervention: needsIntervention,
          isAutomatic: isAutomatic,
          isClosed: isClosed,
          tickets: List.unmodifiable(group),
        ),
      );
    }

    events.sort((a, b) {
      final time = b.occurredAt.compareTo(a.occurredAt);
      if (time != 0) return time;
      return a.severityRank.compareTo(b.severityRank);
    });
    return events;
  }

  static MonitoringEventKind _classifyKind(SupportTicket ticket) {
    final subject = ticket.subject.toLowerCase();
    final body = '${ticket.message} ${ticket.lastMessageBody ?? ''}'
        .toLowerCase();
    final custody =
        subject.contains('đang giữ hàng') ||
        subject.contains('cần xác minh hành trình') ||
        body.contains('cskh cần liên hệ xác minh') ||
        body.contains('hàng đã nhận');
    if (custody) {
      if (subject.contains('mất gps') || body.contains('gps')) {
        return MonitoringEventKind.lostGpsCustody;
      }
      return MonitoringEventKind.custodyVerify;
    }
    if (body.contains('chưa xuất phát')) {
      return MonitoringEventKind.notDeparted;
    }
    if (body.contains('không nhận được vị trí gps') ||
        subject.contains('mất gps')) {
      return MonitoringEventKind.gpsLostReclaimed;
    }
    if (subject.contains('thu hồi phân công') ||
        subject.contains('tìm tài xế thay thế')) {
      return MonitoringEventKind.reclaimed;
    }
    if (ticket.hasHumanConversation ||
        ticket.lastMessageRole == 'driver' ||
        ticket.lastMessageRole == 'customer') {
      return MonitoringEventKind.participantReply;
    }
    return MonitoringEventKind.other;
  }

  static String _dedupKindKey(MonitoringEventKind kind) => switch (kind) {
    MonitoringEventKind.lostGpsCustody ||
    MonitoringEventKind.custodyVerify => 'custody',
    MonitoringEventKind.notDeparted => 'not_departed',
    MonitoringEventKind.gpsLostReclaimed => 'gps_reclaimed',
    MonitoringEventKind.reclaimed => 'reclaimed',
    MonitoringEventKind.participantReply => 'reply',
    MonitoringEventKind.other => 'other',
  };

  static int _severityOf(MonitoringEventKind kind) => switch (kind) {
    MonitoringEventKind.lostGpsCustody => 0,
    MonitoringEventKind.custodyVerify => 1,
    MonitoringEventKind.participantReply => 2,
    MonitoringEventKind.gpsLostReclaimed => 3,
    MonitoringEventKind.notDeparted => 4,
    MonitoringEventKind.reclaimed => 5,
    MonitoringEventKind.other => 6,
  };

  static String _eventTitle(
    MonitoringEventKind kind,
    SupportTicket ticket,
  ) => switch (kind) {
    MonitoringEventKind.lostGpsCustody => 'Mất GPS khi đang giữ hàng',
    MonitoringEventKind.custodyVerify => 'Cần xác minh hành trình & hàng hóa',
    MonitoringEventKind.participantReply => 'Có trao đổi mới cần CSKH xử lý',
    MonitoringEventKind.notDeparted =>
      'Chưa xuất phát sau 10 phút · Thu hồi phân công',
    MonitoringEventKind.gpsLostReclaimed =>
      'Mất GPS trước nhận hàng · Thu hồi phân công',
    MonitoringEventKind.reclaimed => 'Thu hồi phân công · Tìm tài xế thay thế',
    MonitoringEventKind.other => ticket.subject.replaceFirst(
      RegExp(r'^Giám sát:\s*', caseSensitive: false),
      '',
    ),
  };

  static String _normalizeBody(String text) => CaseMessageContent.decode(
    text,
  ).text.trim().replaceAll(RegExp(r'\s+'), ' ');
}
