import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_monitoring_strings.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import 'support_work_theme.dart';

/// Khối tóm tắt lý do cảnh báo giám sát (viền trái đỏ/vàng, lý do, thời điểm phát sinh & thời gian trôi qua).
class SupportMonitoringOverview extends StatelessWidget {
  const SupportMonitoringOverview({
    required this.ticket,
    this.automatic,
    this.messages,
    super.key,
  });
  final SupportTicket ticket;
  final bool? automatic;
  final List<CaseMessage>? messages;

  @override
  Widget build(BuildContext context) {
    final useWorkTokens = isSupportWorkSurface(context);
    final isAutomatic = automatic ?? ticket.isAutomaticMonitoringNotice;
    final closed = ticket.status.isClosed;
    final body = ticket.lastMessageBody ?? ticket.message;
    final lostGps =
        ticket.subject.toLowerCase().contains('mất gps') ||
        body.toLowerCase().contains('mất gps');
    final custody =
        lostGps ||
        ticket.subject.contains('cần xác minh hành trình') ||
        body.contains('CSKH cần liên hệ xác minh') ||
        (messages?.any(
              (item) =>
                  item.isSystem &&
                  item.body.contains('CSKH cần liên hệ xác minh'),
            ) ??
            false);

    final accentColor = closed
        ? (useWorkTokens
              ? SupportWorkColors.textSecondary
              : AppColors.textSecondary)
        : useWorkTokens
        ? (isAutomatic
              ? SupportWorkColors.cyan
              : custody
              ? SupportWorkColors.error
              : SupportWorkColors.warning)
        : (isAutomatic
              ? AppColors.info
              : custody
              ? AppColors.error
              : AppColors.warning);

    final bgColor = closed
        ? (useWorkTokens
              ? SupportWorkColors.neutralSoft
              : accentColor.withValues(alpha: 0.06))
        : useWorkTokens
        ? (isAutomatic
              ? SupportWorkColors.cyanSoft.withValues(alpha: 0.55)
              : custody
              ? SupportWorkColors.errorSoft.withValues(alpha: 0.7)
              : SupportWorkColors.warningSoft.withValues(alpha: 0.7))
        : accentColor.withValues(alpha: 0.06);

    final elapsed = DateTime.now().toUtc().difference(ticket.createdAt.toUtc());
    final elapsedText = _formatElapsed(elapsed);
    final createdText = SupportTicketUi.dateTimeLabel(ticket.createdAt);

    final headline = closed
        ? SupportMonitoringStrings.closedHeadline
        : isAutomatic
        ? SupportMonitoringStrings.automaticStatus
        : custody
        ? SupportMonitoringStrings.verify
        : SupportMonitoringStrings.participantRequest;
    final summary = closed
        ? (ticket.resolution?.trim().isNotEmpty ?? false)
              ? ticket.resolution!.trim()
              : SupportMonitoringStrings.closedSummary
        : isAutomatic
        ? SupportMonitoringStrings.automaticSummary
        : custody
        ? SupportMonitoringStrings.verifySummary
        : SupportMonitoringStrings.participantHelp;
    final help = closed
        ? ''
        : isAutomatic
        ? SupportMonitoringStrings.automaticHelp
        : custody
        ? SupportMonitoringStrings.verifyHelp
        : SupportMonitoringStrings.queueHint;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          left: BorderSide(color: accentColor, width: 3.5),
          bottom: BorderSide(
            color: useWorkTokens ? SupportWorkColors.border : AppColors.border,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            closed
                ? CupertinoIcons.checkmark_circle
                : isAutomatic
                ? CupertinoIcons.clock_fill
                : CupertinoIcons.exclamationmark_triangle_fill,
            size: 17,
            color: accentColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      headline,
                      style: useWorkTokens
                          ? SupportWorkText.sans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            )
                          : AppTextStyles.headingSmall,
                    ),
                    Text(
                      'Phát sinh $createdText',
                      style: useWorkTokens
                          ? SupportWorkText.mono(
                              fontSize: 11.5,
                              color: SupportWorkColors.textSecondary,
                            )
                          : AppTextStyles.bodySmall,
                    ),
                    if (!ticket.status.isClosed && elapsed.inMinutes >= 1)
                      SupportWorkTag(
                        label: lostGps
                            ? 'Mất GPS $elapsedText'
                            : 'Đã $elapsedText',
                        foreground: accentColor,
                        background: accentColor.withValues(alpha: 0.14),
                        border: accentColor.withValues(alpha: 0.45),
                        mono: true,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  maxLines: closed ? 2 : null,
                  overflow: closed ? TextOverflow.ellipsis : null,
                  style: useWorkTokens
                      ? SupportWorkText.sans(
                          fontSize: 13,
                          color: SupportWorkColors.text,
                        )
                      : AppTextStyles.bodyMedium,
                ),
                if (help.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    help,
                    style: useWorkTokens
                        ? SupportWorkText.sans(
                            fontSize: 12,
                            color: SupportWorkColors.textSecondary,
                          )
                        : AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatElapsed(Duration d) {
    if (d.isNegative || d.inMinutes < 1) return '<1p';
    if (d.inMinutes < 60) return '${d.inMinutes}p';
    if (d.inHours < 24) return '${d.inHours}g ${d.inMinutes % 60}p';
    return '${d.inDays}n ${d.inHours % 24}g';
  }
}

class SupportAutomaticMonitoringLog extends StatelessWidget {
  const SupportAutomaticMonitoringLog({
    required this.ticket,
    this.messages,
    super.key,
  });
  final SupportTicket ticket;
  final List<CaseMessage>? messages;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: isDark ? SupportWorkColors.panel : AppColors.bgLight,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SupportMonitoringOverview(ticket: ticket, automatic: true),
          const SizedBox(height: 12),
          Container(
            decoration: isDark
                ? BoxDecoration(
                    color: SupportWorkColors.bgPage,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.border),
                  )
                : null,
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              iconColor: isDark ? SupportWorkColors.cyan : null,
              collapsedIconColor: isDark ? SupportWorkColors.textMuted : null,
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                SupportMonitoringStrings.eventDetails,
                style: isDark
                    ? SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      )
                    : AppTextStyles.labelMedium,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                for (final body in {
                  ticket.message,
                  ...?messages?.map((item) => item.body),
                })
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        CaseMessageContent.decode(body).text,
                        style: isDark
                            ? SupportWorkText.sans(
                                fontSize: 13,
                                color: SupportWorkColors.textSecondary,
                                height: 1.5,
                              )
                            : AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
