class AssistantCardRow {
  const AssistantCardRow({required this.label, required this.value});

  final String label;
  final String value;

  factory AssistantCardRow.fromJson(Map<String, dynamic> json) =>
      AssistantCardRow(
        label: json['label']?.toString() ?? '',
        value: json['value']?.toString() ?? '',
      );
}

class AssistantCardData {
  const AssistantCardData({
    required this.type,
    required this.title,
    required this.rows,
    this.subtitle,
    this.badge,
    this.badgeTone = 'info',
    this.orderId,
    this.trackingCode,
  });

  final String type;
  final String title;
  final String? subtitle;
  final String? badge;
  final String badgeTone;
  final String? orderId;
  final String? trackingCode;
  final List<AssistantCardRow> rows;

  factory AssistantCardData.fromJson(Map<String, dynamic> json) {
    final rawRows = (json['rows'] as List? ?? const [])
        .whereType<Map>()
        .map((r) => AssistantCardRow.fromJson(Map<String, dynamic>.from(r)))
        .toList();
    return AssistantCardData(
      type: json['type']?.toString() ?? 'faq',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString(),
      badge: json['badge']?.toString(),
      badgeTone: json['badgeTone']?.toString() ?? 'info',
      orderId: json['orderId']?.toString(),
      trackingCode: json['trackingCode']?.toString(),
      rows: rawRows,
    );
  }
}

class AssistantSuggestion {
  const AssistantSuggestion({required this.id, required this.label});

  final String id;
  final String label;

  factory AssistantSuggestion.fromJson(Map<String, dynamic> json) =>
      AssistantSuggestion(
        id: json['id']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
      );
}

/// Đơn chưa hoàn tất được chọn để hỗ trợ.
class AssistantSupportOrder {
  const AssistantSupportOrder({
    required this.id,
    required this.trackingCode,
    required this.statusLabel,
    required this.pickupAddress,
    required this.deliveryAddress,
    this.issueOptions = const [],
  });

  final String id;
  final String trackingCode;
  final String statusLabel;
  final String pickupAddress;
  final String deliveryAddress;
  final List<AssistantSuggestion> issueOptions;

  factory AssistantSupportOrder.fromJson(Map<String, dynamic> json) =>
      AssistantSupportOrder(
        id: json['id']?.toString() ?? '',
        trackingCode: json['tracking_code']?.toString() ?? '',
        statusLabel: json['status_label']?.toString() ?? '',
        pickupAddress: json['pickup_address']?.toString() ?? '',
        deliveryAddress: json['delivery_address']?.toString() ?? '',
        issueOptions: (json['issue_options'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (o) =>
                  AssistantSuggestion.fromJson(Map<String, dynamic>.from(o)),
            )
            .toList(),
      );
}

class AssistantActiveOrders {
  const AssistantActiveOrders({
    required this.orders,
    required this.issueOptions,
  });

  final List<AssistantSupportOrder> orders;
  final List<AssistantSuggestion> issueOptions;

  factory AssistantActiveOrders.fromJson(Map<String, dynamic> json) {
    return AssistantActiveOrders(
      orders: (json['orders'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (o) => AssistantSupportOrder.fromJson(Map<String, dynamic>.from(o)),
          )
          .toList(),
      issueOptions: (json['issue_options'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (o) => AssistantSuggestion.fromJson(Map<String, dynamic>.from(o)),
          )
          .toList(),
    );
  }
}

class AssistantReply {
  const AssistantReply({
    required this.answer,
    required this.cards,
    required this.toolsUsed,
    required this.needsSupport,
    this.provider = 'fallback',
    this.suggestions = const [],
    this.issueType,
    this.issueLabel,
    this.selectedOrder,
  });

  final String answer;
  final List<AssistantCardData> cards;
  final List<String> toolsUsed;
  final bool needsSupport;
  final String provider;

  /// Lựa chọn loại sự cố khi trợ lý cần người dùng làm rõ.
  final List<AssistantSuggestion> suggestions;
  final String? issueType;
  final String? issueLabel;

  /// Đơn đang chạy được backend tự động nhận diện khi người dùng nhập thẳng sự cố.
  final AssistantSupportOrder? selectedOrder;

  factory AssistantReply.fromJson(Map<String, dynamic> json) {
    final rawCards = (json['cards'] as List? ?? const [])
        .whereType<Map>()
        .map((c) => AssistantCardData.fromJson(Map<String, dynamic>.from(c)))
        .toList();
    final rawTools = (json['tools_used'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();
    return AssistantReply(
      answer: json['answer']?.toString() ?? '',
      cards: rawCards,
      toolsUsed: rawTools,
      needsSupport: json['needs_support'] == true,
      provider: json['provider']?.toString() ?? 'fallback',
      suggestions: (json['suggestions'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (s) => AssistantSuggestion.fromJson(Map<String, dynamic>.from(s)),
          )
          .toList(),
      issueType: json['issue_type']?.toString(),
      issueLabel: json['issue_label']?.toString(),
      selectedOrder: json['selected_order'] is Map
          ? AssistantSupportOrder.fromJson(
              Map<String, dynamic>.from(json['selected_order'] as Map),
            )
          : null,
    );
  }
}

class AssistantHandoffResult {
  const AssistantHandoffResult({required this.ticketId, required this.subject});

  final String ticketId;
  final String subject;
}

class AssistantExchange {
  const AssistantExchange({
    required this.question,
    this.reply,
    this.failed = false,
    this.issueType,
  });

  final String question;
  final AssistantReply? reply;
  final bool failed;

  /// Loại sự cố người dùng đã chọn bằng chip (để gửi lại khi thử lại).
  final String? issueType;

  String? get firstOrderId {
    final cards = reply?.cards ?? const [];
    for (final card in cards) {
      if (card.orderId != null && card.orderId!.isNotEmpty) {
        return card.orderId;
      }
    }
    return null;
  }
}
