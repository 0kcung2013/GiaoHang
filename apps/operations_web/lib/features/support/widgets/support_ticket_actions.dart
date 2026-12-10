import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../models/support_ticket_policy.dart';
import 'support_work_theme.dart';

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
  final VoidCallback? onConvert;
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
      final canAccept = ticket.assignedTo == null && !ticket.status.isClosed;
      final canConvert =
          onConvert != null &&
          assignedToMe &&
          !ticket.status.isClosed &&
          ticket.riskReportId == null;

      return Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          if (canAccept)
            OutlinedButton.icon(
              key: const Key('work-primary-accept'),
              onPressed: busy ? null : onAccept,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.hovered)) {
                    return SupportWorkColors.cyan.withValues(alpha: 0.18);
                  }
                  return SupportWorkColors.cyanSoft;
                }),
                foregroundColor: WidgetStateProperty.all(
                  SupportWorkColors.cyan,
                ),
                minimumSize: WidgetStateProperty.all(const Size(0, 34)),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 12),
                ),
                side: supportWorkFocusSide(
                  SupportWorkColors.cyanBorder,
                  hoverColor: SupportWorkColors.cyan,
                ),
                shape: WidgetStateProperty.all(
                  const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
                textStyle: WidgetStateProperty.all(
                  SupportWorkText.sans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.cyan,
                  ),
                ),
              ),
              icon: const Icon(
                CupertinoIcons.person_badge_plus,
                size: 15,
                color: SupportWorkColors.cyan,
              ),
              label: const Text(SupportTicketStrings.acceptCase),
            ),
          if (canWait || canResume)
            OutlinedButton.icon(
              key: const Key('support-ticket-wait-action'),
              onPressed: busy
                  ? null
                  : () => onTransition(
                      canWait
                          ? SupportTicketStatus.waitingCustomer
                          : SupportTicketStatus.inProgress,
                    ),
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.all(
                  canWait ? SupportWorkColors.warning : SupportWorkColors.cyan,
                ),
                backgroundColor: WidgetStateProperty.all(
                  canWait
                      ? SupportWorkColors.warningSoft
                      : SupportWorkColors.cyanSoft,
                ),
                side: supportWorkFocusSide(
                  canWait
                      ? SupportWorkColors.warningBorder
                      : SupportWorkColors.cyanBorder,
                ),
                minimumSize: WidgetStateProperty.all(const Size(0, 34)),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 10),
                ),
                shape: WidgetStateProperty.all(
                  const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
                textStyle: WidgetStateProperty.all(
                  SupportWorkText.sans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              icon: Icon(
                canWait ? CupertinoIcons.clock : CupertinoIcons.play_arrow_solid,
                size: 13.5,
                color: canWait
                    ? SupportWorkColors.warning
                    : SupportWorkColors.cyan,
              ),
              label: Text(
                canWait
                    ? SupportTicketStrings.waitForRequester
                    : SupportTicketStrings.resumeWork,
              ),
            ),
          if (ticket.isMonitoring && canConvert)
            OutlinedButton.icon(
              key: const Key('work-monitoring-convert-risk'),
              onPressed: busy ? null : onConvert,
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.all(
                  SupportWorkColors.error,
                ),
                backgroundColor: WidgetStateProperty.all(
                  SupportWorkColors.errorSoft,
                ),
                side: supportWorkFocusSide(SupportWorkColors.errorBorder),
                minimumSize: WidgetStateProperty.all(const Size(0, 34)),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 10),
                ),
                shape: WidgetStateProperty.all(
                  const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
                textStyle: WidgetStateProperty.all(
                  SupportWorkText.sans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              icon: const Icon(
                CupertinoIcons.exclamationmark_shield,
                size: 14,
                color: SupportWorkColors.error,
              ),
              label: const Text('Chuyển sự cố'),
            ),
          if (canFinish)
            OutlinedButton.icon(
              key: const Key('work-primary-finish'),
              onPressed: busy
                  ? null
                  : completionBlocked
                  ? onShowContext
                  : () => onTransition(SupportTicketStatus.resolved),
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.all(
                  completionBlocked
                      ? SupportWorkColors.warning
                      : SupportWorkColors.success,
                ),
                backgroundColor: WidgetStateProperty.all(
                  completionBlocked
                      ? SupportWorkColors.warningSoft
                      : SupportWorkColors.successSoft,
                ),
                side: supportWorkFocusSide(
                  completionBlocked
                      ? SupportWorkColors.warningBorder
                      : SupportWorkColors.successBorder,
                ),
                minimumSize: WidgetStateProperty.all(const Size(0, 34)),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 11),
                ),
                shape: WidgetStateProperty.all(
                  const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
                textStyle: WidgetStateProperty.all(
                  SupportWorkText.sans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              icon: Icon(
                completionBlocked
                    ? CupertinoIcons.exclamationmark_circle
                    : CupertinoIcons.checkmark_circle,
                size: 15,
                color: completionBlocked
                    ? SupportWorkColors.warning
                    : SupportWorkColors.success,
              ),
              label: Text(
                completionBlocked
                    ? SupportTicketStrings.viewCompletionBlockers
                    : SupportTicketStrings.finishCase,
              ),
            ),
          PopupMenuButton<VoidCallback>(
            key: const Key('support-work-case-menu'),
            tooltip: SupportTicketStrings.caseActions,
            color: SupportWorkColors.panel,
            offset: const Offset(0, 36),
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              if (!ticket.status.isClosed &&
                  !assignedToMe &&
                  ticket.assignedTo != null &&
                  isAdmin)
                PopupMenuItem(
                  key: const Key('takeover-support-ticket'),
                  enabled: !busy,
                  value: onTakeOver,
                  height: 38,
                  child: const _MenuItemRow(
                    icon: CupertinoIcons.person_2,
                    label: 'Tiếp quản',
                  ),
                ),
              if (canConvert)
                PopupMenuItem(
                  enabled: !busy,
                  value: onConvert,
                  height: 38,
                  child: const _MenuItemRow(
                    icon: CupertinoIcons.shield,
                    label: SupportTicketStrings.convertToIncident,
                  ),
                ),
              PopupMenuItem(
                enabled: onRefresh != null,
                value: onRefresh,
                height: 38,
                child: const _MenuItemRow(
                  icon: CupertinoIcons.arrow_2_circlepath,
                  label: SupportTicketStrings.refreshCase,
                ),
              ),
              if (onClose != null)
                PopupMenuItem(
                  value: onClose,
                  height: 38,
                  child: const _MenuItemRow(
                    icon: CupertinoIcons.xmark,
                    label: SupportTicketStrings.closeCase,
                  ),
                ),
            ],
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(color: SupportWorkColors.border),
              ),
              child: const Icon(
                CupertinoIcons.ellipsis,
                size: 16,
                color: SupportWorkColors.textSecondary,
              ),
            ),
          ),
        ],
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceStrong : AppColors.bgCard,
        border: Border(
          top: BorderSide(
            color: isDark ? ReviewHudColors.border : AppColors.border,
          ),
        ),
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
          if (onConvert != null &&
              assignedToMe &&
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
          else if (!ticket.status.isClosed && !assignedToMe && isAdmin)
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
                color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
              ),
            )
          else if (assignedToMe && transitions.isNotEmpty)
            FilledButton.icon(
              key: const Key('finish-support-ticket'),
              onPressed: busy || completionBlocked
                  ? null
                  : () => onTransition(SupportTicketStatus.resolved),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Kết thúc'),
            ),
        ],
      ),
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: SupportWorkColors.textSecondary),
      const SizedBox(width: 9),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SupportWorkText.sans(
            fontSize: 13,
            color: SupportWorkColors.text,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ],
  );
}
