import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';

class SupportWorkQueue extends StatelessWidget {
  const SupportWorkQueue({
    required this.queue,
    required this.detail,
    required this.onBack,
    super.key,
  });

  final Widget queue;
  final Widget? detail;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (constraints.maxWidth < 900 * scale) {
        if (detail == null) return queue;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: onBack,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.primary,
              ),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text(SupportTicketStrings.backToWork),
            ),
            Expanded(child: detail!),
          ],
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: (constraints.maxWidth * 0.31).clamp(352.0, 408.0),
            child: queue,
          ),
          const VerticalDivider(width: 1, color: AppColors.border),
          Expanded(
            child:
                detail ??
                Center(
                  child: Text(
                    SupportTicketStrings.selectWork,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
          ),
        ],
      );
    },
  );
}

class SupportWorkRow extends StatelessWidget {
  const SupportWorkRow({
    required this.ticket,
    required this.selected,
    required this.onOpen,
    super.key,
  });

  final SupportTicket ticket;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final nextAction = switch (ticket.status) {
      _ when ticket.responseOverdue => SupportTicketStrings.workOverdue,
      SupportTicketStatus.open => SupportTicketStrings.unassigned,
      SupportTicketStatus.waitingCustomer =>
        SupportTicketStrings.waitingForRequester,
      SupportTicketStatus.waitingAdmin => SupportTicketStrings.waitingForAdmin,
      SupportTicketStatus.resolved ||
      SupportTicketStatus.closed => SupportTicketStrings.workFinished,
      _ when ticket.needsReply => SupportTicketStrings.workReply,
      _ => SupportTicketStrings.workVerify,
    };
    final metadata = [
      if (ticket.orderId != null)
        ticket.trackingCode ?? SupportTicketUi.shortId(ticket.orderId!),
      ticket.requesterName ??
          SupportTicketUi.requesterRoleLabel(ticket.requesterRole),
    ].join(' · ');
    final workContext = [
      if (ticket.assignedTo != null)
        ticket.assignedToName ?? SupportTicketStrings.assigned,
      if (!ticket.status.isClosed &&
          ticket.firstResponseAt == null &&
          ticket.responseDueAt != null)
        SupportTicketUi.dateTimeLabel(ticket.responseDueAt!),
    ].join(' · ');

    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? AppColors.accentLight : AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.md,
          side: BorderSide(
            color: selected ? AppColors.accent : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.all(AppSpacing.md),
          title: Text(ticket.subject, style: AppTextStyles.labelLarge),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metadata,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                nextAction,
                style: AppTextStyles.labelMedium.copyWith(
                  color: ticket.responseOverdue
                      ? AppColors.error
                      : AppColors.primary,
                ),
              ),
              if (workContext.isNotEmpty)
                Text(
                  workContext,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          trailing: const Icon(Icons.chevron_right_rounded, size: 20),
          onTap: onOpen,
        ),
      ),
    );
  }
}

class SupportWorkSyncStatus extends StatelessWidget {
  const SupportWorkSyncStatus({
    required this.updating,
    required this.failed,
    required this.lastSync,
    required this.onRetry,
    super.key,
  });

  final bool updating;
  final bool failed;
  final DateTime? lastSync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final time = lastSync;
    return Semantics(
      liveRegion: failed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (updating)
            const LinearProgressIndicator(
              color: AppColors.accent,
              semanticsLabel: SupportTicketStrings.refreshingQueue,
            ),
          if (failed)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  SupportTicketStrings.cannotSyncWork,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.error,
                  ),
                ),
                TextButton(
                  onPressed: updating ? null : onRetry,
                  child: const Text(SupportTicketStrings.retry),
                ),
              ],
            ),
          if (time != null)
            Text(
              SupportTicketStrings.workSyncedAt(
                SupportTicketUi.dateTimeLabel(time),
              ),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
