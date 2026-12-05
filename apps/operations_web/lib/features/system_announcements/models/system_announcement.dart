import '../system_announcement_strings.dart';

enum AnnouncementTarget {
  customer(SystemAnnouncementStrings.customer),
  driver(SystemAnnouncementStrings.driver),
  all(SystemAnnouncementStrings.bothRoles);

  const AnnouncementTarget(this.label);
  final String label;
}

class AnnouncementDraft {
  const AnnouncementDraft({
    required this.requestId,
    required this.target,
    required this.title,
    required this.body,
  });

  final String requestId;
  final AnnouncementTarget target;
  final String title;
  final String body;
}

class SystemAnnouncement {
  const SystemAnnouncement({
    required this.sequence,
    required this.title,
    required this.body,
    required this.target,
    required this.senderName,
    required this.senderRole,
    required this.recipientCount,
    required this.createdAt,
  });

  factory SystemAnnouncement.fromJson(Map<String, dynamic> json) {
    return SystemAnnouncement(
      sequence: (json['sequence'] as num).toInt(),
      title: json['title'] as String,
      body: json['body'] as String,
      target: AnnouncementTarget.values.byName(json['target_role'] as String),
      senderName: json['sender_name'] as String,
      senderRole: json['sender_role'] == 'admin'
          ? SystemAnnouncementStrings.admin
          : SystemAnnouncementStrings.support,
      recipientCount: (json['recipient_count'] as num).toInt(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final int sequence;
  final String title;
  final String body;
  final AnnouncementTarget target;
  final String senderName;
  final String senderRole;
  final int recipientCount;
  final DateTime createdAt;
}
