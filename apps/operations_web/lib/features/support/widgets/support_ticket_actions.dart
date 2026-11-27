import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../models/support_ticket_policy.dart';

class SupportTicketActions extends StatelessWidget {
  const SupportTicketActions({
    required this.ticket,
    required this.assignedToMe,
    required this.isAdmin,
    required this.busy,
    required this.completionBlocked,
    required this.onShowContext,
    required this.onAccept,
    required this.onTakeOver,
    required this.onTransition,
    required this.onConvert,
    this.workQueue = false,
    this.onRefresh,
    this.onClose,
    super.key,
  });

  final SupportTicket ticket;
  final bool assignedToMe;
  final bool isAdmin;
  final bool busy;
  final bool completionBlocked;
  final VoidCallback onShowContext;
  final VoidCallback onAccept;
  final VoidCallback onTakeOver;
  final ValueChanged<SupportTicketStatus> onTransition;
  final VoidCallback onConvert;
  final bool workQueue;
  final VoidCallback? onRefresh;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final transitions = SupportTicketPolicy.allowedTransitions(ticket.status);
    final canWait =
        workQueue &&
        assignedToMe &&
        ticket.status == SupportTicketStatus.inProgress &&
        ticket.firstResponseAt != null &&
        const {'support', 'admin'}.contains(ticket.lastMessageRole);
    final canResume =
        workQueue &&
        assignedToMe &&
        ticket.status == SupportTicketStatus.waitingCustomer;
    if (workQueue) {
      final canFinish = assignedToMe && transitions.isNotEmpty;
      return PopupMenuButton<VoidCallback>(
        key: const Key('support-work-case-menu'),
        tooltip: SupportTicketStrings.caseActions,
        icon: const Icon(Icons.more_horiz_rounded),
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          if (ticket.assignedTo == null && !ticket.status.isClosed)
            PopupMenuItem(
              key: const Key('accept-support-ticket'),
              enabled: !busy,
              value: onAccept,
              child: const Text('Nhận xử lý'),
            ),
          if (!assignedToMe && ticket.assignedTo != null && isAdmin)
            PopupMenuItem(
              key: const Key('takeover-support-ticket'),
              enabled: !busy,
              value: onTakeOver,
              child: const Text('Tiếp quản'),
            ),
          if (canWait || canResume)
            PopupMenuItem(
              key: const Key('support-ticket-wait-action'),
              enabled: !busy,
              value: () => onTransition(
                canWait
                    ? SupportTicketStatus.waitingCustomer
                    : SupportTicketStatus.inProgress,
              ),
              child: Text(
                canWait
                    ? SupportTicketStrings.waitForRequester
                    : SupportTicketStrings.resumeWork,
              ),
            ),
          if (assignedToMe &&
              !ticket.status.isClosed &&
              ticket.riskReportId == null)
            PopupMenuItem(
              enabled: !busy,
              value: onConvert,
              child: const Text('Chuyển báo cáo sự cố'),
            ),
          if (canFinish && !ticket.status.isClosed && completionBlocked)
            PopupMenuItem(
              value: onShowContext,
              child: const Text('Xem việc còn vướng'),
            ),
          if (canFinish)
            PopupMenuItem(
              key: const Key('finish-support-ticket'),
              enabled: !busy && (ticket.status.isClosed || !completionBlocked),
              value: () => onTransition(
                ticket.status.isClosed
                    ? SupportTicketStatus.inProgress
                    : SupportTicketStatus.resolved,
              ),
              child: Text(ticket.status.isClosed ? 'Mở lại' : 'Kết thúc'),
            ),
          const PopupMenuDivider(),
          PopupMenuItem(
            enabled: onRefresh != null,
            value: onRefresh,
            child: const Text(SupportTicketStrings.refreshCase),
          ),
          if (onClose != null)
            PopupMenuItem(
              value: onClose,
              child: const Text(SupportTicketStrings.closeCase),
            ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgCard,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.end,
        children: [
          if (assignedToMe && !ticket.status.isClosed && completionBlocked)
            TextButton.icon(
              onPressed: onShowContext,
              icon: const Icon(Icons.pending_actions_rounded),
              label: const Text('Còn việc cần xử lý · Xem thông tin'),
            ),
          if (assignedToMe &&
              !ticket.status.isClosed &&
              ticket.riskReportId == null)
            TextButton.icon(
              onPressed: busy ? null : onConvert,
              icon: const Icon(Icons.shield_outlined, size: 18),
              label: const Text('Chuyển báo cáo sự cố'),
            ),
          if (ticket.assignedTo == null && !ticket.status.isClosed)
            FilledButton.icon(
              key: const Key('accept-support-ticket'),
              onPressed: busy ? null : onAccept,
              icon: const Icon(Icons.person_add_alt_rounded, size: 18),
              label: const Text('Nhận xử lý'),
            )
          else if (!assignedToMe && isAdmin)
            OutlinedButton.icon(
              key: const Key('takeover-support-ticket'),
              onPressed: busy ? null : onTakeOver,
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: const Text('Tiếp quản'),
            )
          else if (!assignedToMe && ticket.assignedTo != null)
            Text(
              'Đã có người phụ trách',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textMuted,
              ),
            )
          else if (assignedToMe && transitions.isNotEmpty)
            FilledButton.icon(
              key: const Key('finish-support-ticket'),
              onPressed: busy || (!ticket.status.isClosed && completionBlocked)
                  ? null
                  : () => onTransition(
                      ticket.status.isClosed
                          ? SupportTicketStatus.inProgress
                          : SupportTicketStatus.resolved,
                    ),
              icon: Icon(
                ticket.status.isClosed
                    ? Icons.replay_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: Text(ticket.status.isClosed ? 'Mở lại' : 'Kết thúc'),
            ),
        ],
      ),
    );
  }
}
