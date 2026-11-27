import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import 'support_order_context.dart';
import 'support_monitoring_journey_button.dart';
import 'support_next_steps.dart';
import '../models/support_completion_context.dart';
import '../constants/support_ticket_strings.dart';
import '../constants/support_monitoring_strings.dart';

class SupportTicketChatSidebar extends StatelessWidget {
  const SupportTicketChatSidebar({
    required this.ticket,
    this.showOrderContext = false,
    this.completion,
    this.completionLoading = false,
    this.completionError,
    this.onCheckCompletion,
    this.scrollController,
    this.automaticMonitoring,
    this.workQueue = false,
    super.key,
  });

  final SupportTicket ticket;
  final bool showOrderContext;
  final SupportCompletionContext? completion;
  final bool completionLoading;
  final String? completionError;
  final VoidCallback? onCheckCompletion;
  final ScrollController? scrollController;
  final bool? automaticMonitoring;
  final bool workQueue;

  @override
  Widget build(BuildContext context) {
    final automatic = automaticMonitoring ?? ticket.isAutomaticMonitoringNotice;
    final nextSteps = SupportNextSteps(
      ticket: ticket,
      completion: completion,
      loading: completionLoading,
      error: completionError,
      onRetry: onCheckCompletion,
    );
    final orderId = ticket.orderId;
    final orderDetails = showOrderContext && orderId != null
        ? ExpansionTile(
            initiallyExpanded: automatic || workQueue,
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              SupportTicketStrings.orderDetails,
              style: AppTextStyles.labelMedium,
            ),
            children: [
              SupportOrderContext(
                orderId: orderId,
                currentTicketId: ticket.id,
                subject: ticket.subject,
              ),
            ],
          )
        : null;
    return ColoredBox(
      color: AppColors.bgCard,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          if (workQueue && !automatic) ...[
            nextSteps,
            const SizedBox(height: AppSpacing.lg),
          ],
          if (workQueue && orderDetails != null) ...[
            orderDetails,
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(
            SupportTicketStrings.requester,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (ticket.isMonitoring && ticket.orderId != null && !automatic) ...[
            SupportMonitoringJourneyButton(ticket: ticket),
            const SizedBox(height: AppSpacing.lg),
          ],
          _PersonBlock(ticket: ticket),
          if (!automatic && ticket.priority == SupportTicketPriority.high) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: _Badge(
                icon: Icons.flag_rounded,
                label: SupportTicketStrings.highPriority,
                color: AppColors.error,
              ),
            ),
          ],
          if (ticket.requesterPhone?.trim().isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.md),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Số điện thoại người yêu cầu',
              value: ticket.requesterPhone!,
            ),
          ],
          if (ticket.requesterEmail?.trim().isNotEmpty == true) ...[
            const SizedBox(height: AppSpacing.md),
            _InfoRow(
              icon: Icons.email_outlined,
              label: 'Email người yêu cầu',
              value: ticket.requesterEmail!,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (!workQueue && !automatic) nextSteps,
          const SizedBox(height: AppSpacing.lg),
          if (ticket.riskReportId != null)
            OutlinedButton.icon(
              onPressed: () =>
                  context.push('/support-case/${ticket.riskReportId}'),
              icon: const Icon(Icons.shield_outlined),
              label: const Text('Mở sự cố liên quan'),
            ),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.lg),
          _InfoRow(
            icon: Icons.inventory_2_outlined,
            label: 'Đơn hàng',
            value: ticket.orderId == null
                ? 'Chưa gắn đơn'
                : ticket.trackingCode ??
                      '#${SupportTicketUi.shortId(ticket.orderId!)}',
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: Icons.support_agent_rounded,
            label: 'Người phụ trách',
            value: automatic
                ? SupportMonitoringStrings.handledBySystem
                : ticket.assignedTo == null
                ? 'Chưa tiếp nhận'
                : ticket.assignedToName ??
                      SupportTicketUi.shortId(ticket.assignedTo!),
          ),
          if (!workQueue) const SizedBox(height: AppSpacing.xl),
          if (!workQueue)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                SupportTicketStrings.initialMessage,
                style: AppTextStyles.labelMedium,
              ),
              children: [
                Text(
                  CaseMessageContent.decode(ticket.message).text,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          if ((ticket.resolution ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Kết quả xử lý',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(ticket.resolution!, style: AppTextStyles.bodySmall),
          ],
          if (!workQueue && orderDetails != null) orderDetails,
        ],
      ),
    );
  }
}

class _PersonBlock extends StatelessWidget {
  const _PersonBlock({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final roleLabel = SupportTicketUi.requesterRoleLabel(ticket.requesterRole);
    return Row(
      children: [
        Container(
          width: AppSpacing.xl5,
          height: AppSpacing.xl5,
          decoration: const BoxDecoration(
            color: AppColors.bgLight,
            shape: BoxShape.circle,
          ),
          child: Icon(
            SupportTicketUi.requesterRoleIcon(ticket.requesterRole),
            color: AppColors.primary,
            size: 22,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.requesterName ??
                    SupportTicketUi.shortId(ticket.requesterId),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                roleLabel,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: AppColors.textMuted),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              value,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: AppRadius.full,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary),
          ),
        ),
      ],
    ),
  );
}
