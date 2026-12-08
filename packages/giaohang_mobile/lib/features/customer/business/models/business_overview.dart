import 'package:giaohang_domain/giaohang_domain.dart';

/// Số liệu tổng quan của chủ doanh nghiệp, tính từ các đơn gần đây.
///
/// Chỉ dùng cột đã có trên `orders` (`created_at`, `status`,
/// `created_by_user_id`); không cần bảng hoặc RPC mới.
class BusinessOverview {
  const BusinessOverview({
    required this.today,
    required this.month,
    required this.active,
    required this.cancelledToday,
    required this.week,
    required this.byCreator,
    required this.truncated,
  });

  static const activeStatuses = {
    'pending',
    'confirmed',
    'assigned',
    'picking_up',
    'delivering',
  };

  /// Số ngày cần tải để vừa đủ tính tháng hiện tại và biểu đồ 7 ngày.
  static DateTime windowStart(DateTime today) {
    final monthStart = DateTime(today.year, today.month, 1);
    final weekStart = DateTime(today.year, today.month, today.day - 6);
    return monthStart.isBefore(weekStart) ? monthStart : weekStart;
  }

  /// Giới hạn số dòng truy vấn; vượt quá thì cảnh báo số liệu có thể thiếu.
  static const rowLimit = 1000;

  /// Ngưỡng gợi ý nạp ví (chỉ hiển thị nhắc, không chặn tạo đơn).
  static const lowWalletThreshold = 100000;

  final int today;
  final int month;
  final int active;
  final int cancelledToday;

  /// 7 phần tử, từ cũ đến hôm nay.
  final List<int> week;

  /// Số đơn hôm nay / tháng này theo người tạo.
  final Map<String, ({int today, int month})> byCreator;
  final bool truncated;

  int get weekMax => week.fold(0, (max, value) => value > max ? value : max);

  factory BusinessOverview.fromRows(
    List<Map<String, dynamic>> rows,
    DateTime now,
  ) {
    final today = VietnamTime.dateOnly(now);
    final monthStart = DateTime(today.year, today.month, 1);
    final week = List<int>.filled(7, 0);
    final byCreator = <String, ({int today, int month})>{};
    var todayCount = 0, monthCount = 0, active = 0, cancelledToday = 0;
    for (final row in rows) {
      final created = DateTime.tryParse('${row['created_at']}');
      if (created == null) continue;
      final day = VietnamTime.dateOnly(VietnamTime.toWallClock(created));
      final status = '${row['status']}';
      final isToday = day == today;
      final isMonth = !day.isBefore(monthStart);
      final daysAgo = today.difference(day).inDays;
      if (daysAgo >= 0 && daysAgo < 7) week[6 - daysAgo]++;
      if (isToday) {
        todayCount++;
        if (status == 'cancelled') cancelledToday++;
      }
      if (isMonth) monthCount++;
      if (activeStatuses.contains(status)) active++;
      final creator = row['created_by_user_id'];
      if (creator is String && (isToday || isMonth)) {
        final current = byCreator[creator] ?? (today: 0, month: 0);
        byCreator[creator] = (
          today: current.today + (isToday ? 1 : 0),
          month: current.month + (isMonth ? 1 : 0),
        );
      }
    }
    return BusinessOverview(
      today: todayCount,
      month: monthCount,
      active: active,
      cancelledToday: cancelledToday,
      week: week,
      byCreator: byCreator,
      truncated: rows.length >= rowLimit,
    );
  }
}
