import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import 'support_ops_style.dart';

class SupportWorkQueue extends StatelessWidget {
  const SupportWorkQueue({
    required this.toolbar,
    required this.syncStatus,
    required this.queue,
    required this.detail,
    required this.onBack,
    this.backLabel = SupportTicketStrings.backToWork,
    this.emptyDetail,
    this.queueMinWidth = 310.0,
    this.queueMaxWidth = 370.0,
    super.key,
  });

  final Widget queue;
  final Widget toolbar;
  final Widget syncStatus;
  final Widget? detail;
  final VoidCallback onBack;
  final String backLabel;
  final Widget? emptyDetail;
  final double queueMinWidth;
  final double queueMaxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final wide = constraints.maxWidth >= 820 * scale;
      if (!wide && detail != null) {
        return Column(
          key: const ValueKey('compact-work-detail'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: SupportOpsColors.cardBg,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(backLabel),
                ),
              ),
            ),
            const Divider(height: 1, color: SupportOpsColors.cardBorder),
            Expanded(child: detail!),
          ],
        );
      }

      final inbox = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .58),
            child: SingleChildScrollView(primary: false, child: toolbar),
          ),
          syncStatus,
          Expanded(
            child: ColoredBox(color: SupportOpsColors.cardBg, child: queue),
          ),
        ],
      );
      return Material(
        color: SupportOpsColors.cardBg,
        child: wide
            ? Row(
                key: const ValueKey('work-queue-layout'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: (constraints.maxWidth * .28).clamp(
                      queueMinWidth,
                      queueMaxWidth,
                    ),
                    child: inbox,
                  ),
                  const VerticalDivider(
                    width: 1,
                    color: SupportOpsColors.cardBorder,
                  ),
                  Expanded(
                    child:
                        detail ??
                        emptyDetail ??
                        const SupportOpsEmptyDetail(
                          icon: Icons.inbox_outlined,
                          title: SupportTicketStrings.selectWork,
                          subtitle:
                              'Chọn một hồ sơ ở danh sách bên trái để xem chi tiết, trao đổi và cập nhật trạng thái xử lý.',
                        ),
                  ),
                ],
              )
            : inbox,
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
    final overdue = ticket.responseOverdue;
    final label = switch (ticket.status) {
      _ when overdue => SupportTicketStrings.overdue,
      _ when ticket.needsReply && ticket.assignedTo != null =>
        SupportTicketStrings.newReply,
      SupportTicketStatus.waitingCustomer =>
        SupportTicketStrings.waitingForRequester,
      SupportTicketStatus.waitingAdmin => SupportTicketStrings.waitingForAdmin,
      SupportTicketStatus.open when ticket.assignedTo == null =>
        SupportTicketStrings.unassigned,
      _ => null,
    };
    final reference = ticket.orderId == null
        ? ticket.requesterName ??
              SupportTicketUi.requesterRoleLabel(ticket.requesterRole)
        : ticket.trackingCode ?? SupportTicketUi.shortId(ticket.orderId!);
    final isOrderRef = ticket.orderId != null;

    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Material(
          color: selected
              ? SupportOpsColors.selectedBg
              : SupportOpsColors.cardBg,
          borderRadius: AppRadius.md,
          child: InkWell(
            borderRadius: AppRadius.md,
            hoverColor: SupportOpsColors.cardHover,
            onTap: onOpen,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: AppRadius.md,
                border: Border.all(
                  color: selected
                      ? SupportOpsColors.accent
                      : SupportOpsColors.cardBorder,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticket.subject,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: SupportOpsColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        reference,
                        style: isOrderRef
                            ? AppTextStyles.mono.copyWith(
                                fontSize: 12,
                                color: SupportOpsColors.inkSecondary,
                              )
                            : AppTextStyles.bodySmall.copyWith(
                                color: SupportOpsColors.inkMuted,
                                fontSize: 12,
                              ),
                      ),
                      if (label != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: overdue
                                ? SupportOpsColors.criticalBg
                                : SupportOpsColors.accentSoft,
                            borderRadius: AppRadius.xs,
                            border: Border.all(
                              color: overdue
                                  ? SupportOpsColors.criticalBorder
                                  : SupportOpsColors.accentBorder,
                            ),
                          ),
                          child: Text(
                            label,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: overdue
                                  ? SupportOpsColors.criticalText
                                  : SupportOpsColors.accentDark,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SupportWorkSyncStatus extends StatelessWidget {
  const SupportWorkSyncStatus({
    required this.updating,
    required this.failed,
    required this.onRetry,
    super.key,
  });

  final bool updating;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Semantics(
        liveRegion: true,
        child: Container(
          color: SupportOpsColors.criticalBg,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 4,
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                SupportTicketStrings.cannotSyncWork,
                style: AppTextStyles.labelSmall.copyWith(
                  color: SupportOpsColors.criticalText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: updating ? null : onRetry,
                child: const Text(SupportTicketStrings.retry),
              ),
            ],
          ),
        ),
      );
    }
    return updating
        ? const LinearProgressIndicator(
            minHeight: 2,
            color: SupportOpsColors.accent,
            semanticsLabel: SupportTicketStrings.refreshingQueue,
          )
        : const SizedBox.shrink();
  }
}
