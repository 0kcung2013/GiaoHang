import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import '../constants/support_monitoring_strings.dart';
import '../constants/support_ticket_strings.dart';
import '../../account_controls/widgets/account_context_link.dart';

class SupportTicketDetailHeader extends StatelessWidget {
  const SupportTicketDetailHeader({
    required this.ticket,
    this.onRefresh,
    this.onClose,
    this.statusLabel,
    super.key,
  });
  final SupportTicket ticket;
  final VoidCallback? onRefresh;
  final VoidCallback? onClose;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusTone = SupportTicketUi.statusColor(ticket.status);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl2,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceStrong : AppColors.bgCard,
        border: Border(
          bottom: BorderSide(
            color: isDark ? ReviewHudColors.border : AppColors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
              borderRadius: AppRadius.md,
              border: isDark
                  ? Border.all(color: ReviewHudColors.border)
                  : null,
            ),
            child: Icon(
              ticket.isAutomaticMonitoringNotice
                  ? Icons.history_rounded
                  : Icons.support_agent_rounded,
              size: 22,
              color: isDark ? ReviewHudColors.cyan : AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.isAutomaticMonitoringNotice
                      ? SupportMonitoringStrings.reclaimed
                      : ticket.subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '#${SupportTicketUi.shortId(ticket.id)} · ${SupportTicketUi.dateTimeLabel(ticket.createdAt)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? ReviewHudColors.textSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusTone.withValues(alpha: isDark ? 0.18 : .08),
                        borderRadius: BorderRadius.circular(4),
                        border: isDark
                            ? Border.all(
                                color: statusTone.withValues(alpha: 0.5),
                              )
                            : null,
                      ),
                      child: Text(
                        ticket.isAutomaticMonitoringNotice
                            ? SupportMonitoringStrings.automaticStatus
                            : statusLabel ??
                                  SupportTicketUi.statusLabel(ticket.status),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: isDark
                              ? ReviewHudColors.text
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onRefresh != null)
            IconButton(
              tooltip: SupportTicketStrings.refreshCase,
              color: isDark ? ReviewHudColors.cyan : null,
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          IconButton(
            tooltip: SupportTicketStrings.closeCase,
            onPressed:
                onClose ??
                () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.pop(context);
                  } else {
                    context.go(
                      ticket.isMonitoring
                          ? '/support-monitoring'
                          : '/support-home',
                    );
                  }
                },
            color: isDark
                ? ReviewHudColors.textSecondary
                : AppColors.textSecondary,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class SupportTicketContext extends StatelessWidget {
  const SupportTicketContext({required this.ticket, super.key});
  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.bgCard,
      borderRadius: AppRadius.lg,
      border: Border.all(color: AppColors.border),
    ),
    child: Wrap(
      spacing: AppSpacing.xl,
      runSpacing: AppSpacing.md,
      children: [
        _ContextItem(
          icon: SupportTicketUi.requesterRoleIcon(ticket.requesterRole),
          label: SupportTicketUi.requesterRoleLabel(ticket.requesterRole),
          value:
              ticket.requesterName ??
              SupportTicketUi.shortId(ticket.requesterId),
        ),
        if (ticket.requesterRole == 'customer' ||
            ticket.requesterRole == 'driver')
          AccountContextLink(userId: ticket.requesterId, ticketId: ticket.id),
        _ContextItem(
          icon: Icons.inventory_2_outlined,
          label: 'Đơn hàng',
          value: ticket.orderId == null
              ? 'Chưa gắn đơn hàng'
              : SupportTicketUi.shortId(ticket.orderId!),
        ),
        _ContextItem(
          icon: Icons.support_agent_rounded,
          label: 'Người phụ trách',
          value: ticket.assignedTo == null
              ? 'Chưa có người phụ trách'
              : ticket.assignedToName ??
                    SupportTicketUi.shortId(ticket.assignedTo!),
        ),
      ],
    ),
  );
}

class SupportContentBlock extends StatelessWidget {
  const SupportContentBlock({
    required this.title,
    required this.body,
    this.color,
    super.key,
  });
  final String title;
  final String body;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.bgCard,
      borderRadius: AppRadius.lg,
      border: Border.all(color: color ?? AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(body, style: AppTextStyles.bodyMedium),
      ],
    ),
  );
}

class _ContextItem extends StatelessWidget {
  const _ContextItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 205,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.textMuted),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SupportTicketBadge extends StatelessWidget {
  const SupportTicketBadge({
    required this.icon,
    required this.label,
    required this.color,
    super.key,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: AppRadius.full,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: AppTextStyles.labelSmall.copyWith(color: color)),
      ],
    ),
  );
}
