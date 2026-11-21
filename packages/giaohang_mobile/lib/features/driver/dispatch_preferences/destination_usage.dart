class DestinationUsage {
  const DestinationUsage({
    required this.usedToday,
    required this.dailyLimit,
    required this.serverNow,
    required this.resetsAt,
  });

  final int usedToday;
  final int dailyLimit;
  final DateTime serverNow;
  final DateTime resetsAt;
  int get remaining => (dailyLimit - usedToday).clamp(0, dailyLimit);

  factory DestinationUsage.fromJson(Map<String, dynamic> json) =>
      DestinationUsage(
        usedToday: (json['used_today'] as num).toInt(),
        dailyLimit: (json['daily_limit'] as num).toInt(),
        serverNow: DateTime.parse(json['server_now'] as String),
        resetsAt: DateTime.parse(json['resets_at'] as String),
      );

  Map<String, dynamic> toJson() => {
    'used_today': usedToday,
    'daily_limit': dailyLimit,
    'server_now': serverNow.toUtc().toIso8601String(),
    'resets_at': resetsAt.toUtc().toIso8601String(),
  };
}
