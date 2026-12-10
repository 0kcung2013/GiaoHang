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

class AssistantReply {
  const AssistantReply({
    required this.answer,
    required this.cards,
    required this.toolsUsed,
    required this.needsSupport,
    this.provider = 'fallback',
  });

  final String answer;
  final List<AssistantCardData> cards;
  final List<String> toolsUsed;
  final bool needsSupport;
  final String provider;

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
  });

  final String question;
  final AssistantReply? reply;
  final bool failed;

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
