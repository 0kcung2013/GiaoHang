import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import 'support_work_theme.dart';

/// Nhóm lọc nhanh bổ sung trong hàng đợi Công việc CSKH.
enum SupportWorkFilter {
  all('Tất cả'),
  overdue('Quá hạn SLA'),
  unassigned('Chưa nhận'),
  order('Hỗ trợ đơn'),
  monitoring('Giám sát'),
  general('Hỗ trợ chung');

  const SupportWorkFilter(this.label);
  final String label;

  bool matches(SupportTicket ticket) => switch (this) {
    all => true,
    overdue => ticket.responseOverdue,
    unassigned => ticket.assignedTo == null && !ticket.status.isClosed,
    order =>
      !ticket.isMonitoring && (ticket.orderId?.trim().isNotEmpty ?? false),
    monitoring => ticket.isMonitoring && !ticket.isAutomaticMonitoringNotice,
    general => !ticket.isMonitoring && (ticket.orderId?.trim().isEmpty ?? true),
  };
}

/// Mẫu phản hồi nhanh cho các tình huống xử lý giao hàng lặp lại.
const supportWorkQuickReplies = <({String label, String body})>[
  (
    label: 'Đã tiếp nhận',
    body:
        'CSKH đã tiếp nhận yêu cầu của bạn và đang kiểm tra thông tin đơn hàng. Vui lòng chờ trong ít phút nhé.',
  ),
  (
    label: 'Xác nhận SĐT/địa chỉ',
    body:
        'Bạn vui lòng xác nhận lại số điện thoại và địa chỉ giao nhận chính xác để CSKH hỗ trợ tài xế kịp thời nhé.',
  ),
  (
    label: 'Liên hệ tài xế',
    body:
        'CSKH đang liên hệ tài xế phụ trách và đối chiếu hành trình GPS, sẽ cập nhật lại cho bạn ngay khi có kết quả.',
  ),
  (
    label: 'Đối soát COD',
    body:
        'CSKH đang đối soát khoản thu hộ COD và chứng từ giao nhận của đơn hàng, sẽ phản hồi chi tiết cho bạn ngay.',
  ),
];

/// Tính nhãn SLA và màu ngữ nghĩa theo spec Dark HUD.
({
  String label,
  Color foreground,
  Color background,
  Color border,
  bool urgent,
})
supportWorkSlaTag(SupportTicket ticket, {DateTime? now}) {
  if (ticket.status.isClosed) {
    return (
      label: 'Đã kết thúc',
      foreground: SupportWorkColors.success,
      background: SupportWorkColors.successSoft,
      border: SupportWorkColors.successBorder,
      urgent: false,
    );
  }
  if (ticket.firstResponseAt != null) {
    return (
      label: 'Đã phản hồi',
      foreground: SupportWorkColors.success,
      background: SupportWorkColors.successSoft,
      border: SupportWorkColors.successBorder,
      urgent: false,
    );
  }
  final due = ticket.responseDueAt;
  if (due == null) {
    return (
      label: 'Chờ phản hồi',
      foreground: SupportWorkColors.warning,
      background: SupportWorkColors.warningSoft,
      border: SupportWorkColors.warningBorder,
      urgent: false,
    );
  }
  final current = (now ?? DateTime.now()).toUtc();
  final diff = due.toUtc().difference(current);
  if (diff.isNegative) {
    final elapsed = diff.abs();
    return (
      label: 'Quá hạn ${_shortDuration(elapsed)}',
      foreground: SupportWorkColors.error,
      background: SupportWorkColors.errorSoft,
      border: SupportWorkColors.errorBorder,
      urgent: true,
    );
  }
  if (diff.inMinutes <= 5) {
    return (
      label: 'Còn ${diff.inMinutes < 1 ? '<1p' : '${diff.inMinutes}p'}',
      foreground: SupportWorkColors.warning,
      background: SupportWorkColors.warningSoft,
      border: SupportWorkColors.warningBorder,
      urgent: true,
    );
  }
  return (
    label: 'Hạn ${_shortDuration(diff)}',
    foreground: SupportWorkColors.cyan,
    background: SupportWorkColors.cyanSoft,
    border: SupportWorkColors.cyanBorder,
    urgent: false,
  );
}

/// Tính nhãn SLA phản hồi đầu theo giờ hiện tại.
({String label, Color tone, bool urgent}) supportWorkSlaBadge(
  SupportTicket ticket, {
  DateTime? now,
}) {
  final tag = supportWorkSlaTag(ticket, now: now);
  return (label: tag.label, tone: tag.foreground, urgent: tag.urgent);
}

String _shortDuration(Duration d) {
  if (d.inMinutes < 1) return '<1p';
  if (d.inMinutes < 60) return '${d.inMinutes}p';
  if (d.inHours < 24) return '${d.inHours}h';
  return '${d.inDays}d';
}

class SupportWorkHudEmptyDetail extends StatelessWidget {
  const SupportWorkHudEmptyDetail({
    this.label = SupportTicketStrings.selectWork,
    super.key,
  });

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyMedium.copyWith(
          color: ReviewHudColors.textSecondary,
        ),
      ),
    ),
  );
}
