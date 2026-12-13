import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/utils/support_ticket_ui.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_orders/widgets/support_order_proofs.dart';
import '../constants/support_returns_strings.dart';
import '../models/support_return_record.dart';
import 'support_return_progress.dart';

class SupportReturnCasePanel extends StatelessWidget {
  const SupportReturnCasePanel({
    required this.record,
    required this.proofRepository,
    required this.onCreateDispute,
    required this.onOpenTicket,
    required this.onOpenRisk,
    required this.onOpenJourney,
    required this.onOpenOrder,
    required this.onClose,
    super.key,
  });

  final SupportReturnRecord record;
  final SupportOrderRepository proofRepository;
  final VoidCallback onCreateDispute,
      onOpenRisk,
      onOpenJourney,
      onOpenOrder,
      onClose;
  final ValueChanged<SupportTicket> onOpenTicket;

  @override
  Widget build(BuildContext context) {
    final mission = record.mission;
    final statusTone = _statusColors(mission.status);

    return ColoredBox(
      color: SupportWorkColors.bgPage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: SupportWorkColors.panel,
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: statusTone.bg,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: statusTone.border),
                  ),
                  child: Icon(
                    Icons.assignment_return_outlined,
                    size: 17,
                    color: statusTone.fg,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        record.order.trackingCode,
                        style: SupportWorkText.mono(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                      ),
                      SupportWorkTag(
                        label: SupportOrderUi.statusLabel(
                          mission.status == OrderReturnStatus.approved
                              ? 'return_approved'
                              : mission.status.name,
                        ),
                        foreground: statusTone.fg,
                        background: statusTone.bg,
                        border: statusTone.border,
                        dot: true,
                      ),
                      if (record.openDisputes.isNotEmpty)
                        SupportWorkTag(
                          label: SupportReturnsStrings.openCount(
                            record.openDisputes.length,
                          ),
                          icon: Icons.report_problem_outlined,
                          foreground: SupportWorkColors.warning,
                          background: SupportWorkColors.warningSoft,
                          border: SupportWorkColors.warningBorder,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: SupportReturnsStrings.close,
                  onPressed: onClose,
                  color: SupportWorkColors.textSecondary,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: SupportWorkColors.border),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey('return-detail-${mission.id}'),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 680;
                  final handoffCard = _section(
                    SupportReturnsStrings.handoff,
                    icon: Icons.handshake_outlined,
                    children: [
                      _factGrid([
                        (
                          SupportReturnsStrings.returnDriver,
                          record.driverName ??
                              SupportReturnsStrings.unknownDriver,
                          false,
                        ),
                        (
                          SupportReturnsStrings.receiver,
                          mission.receiverName,
                          false,
                        ),
                        (
                          SupportReturnsStrings.driverEarning,
                          formatVnd(mission.driverReturnEarning),
                          true,
                        ),
                        (
                          SupportReturnsStrings.customerCharge,
                          formatVnd(mission.customerReturnCharge),
                          true,
                        ),
                      ]),
                      const SizedBox(height: AppSpacing.xs),
                      _fact(
                        SupportReturnsStrings.instruction,
                        mission.instruction,
                      ),
                    ],
                  );
                  final milestonesCard = _section(
                    SupportReturnsStrings.milestones,
                    icon: Icons.schedule_rounded,
                    children: [
                      _timelineRow(
                        label: SupportReturnsStrings.approvedAt,
                        time: SupportOrderUi.formatDateTime(mission.approvedAt),
                        done: true,
                        isLast: false,
                      ),
                      _timelineRow(
                        label: SupportReturnsStrings.startedAt,
                        time: mission.startedAt == null
                            ? null
                            : SupportOrderUi.formatDateTime(mission.startedAt!),
                        done: mission.startedAt != null,
                        isLast: false,
                      ),
                      _timelineRow(
                        label: SupportReturnsStrings.returnedAt,
                        time: mission.returnedAt == null
                            ? null
                            : SupportOrderUi.formatDateTime(
                                mission.returnedAt!,
                              ),
                        done: mission.returnedAt != null,
                        isLast: true,
                      ),
                    ],
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SupportReturnProgress(mission: mission),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton.icon(
                            key: const Key('create-return-dispute'),
                            onPressed: onCreateDispute,
                            icon: const Icon(
                              Icons.add_comment_outlined,
                              size: 16,
                            ),
                            label: const Text(
                              SupportReturnsStrings.createDispute,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: onOpenRisk,
                            icon: const Icon(Icons.shield_outlined, size: 16),
                            label: const Text(
                              SupportReturnsStrings.relatedRisk,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: onOpenJourney,
                            icon: const Icon(Icons.route_outlined, size: 16),
                            label: const Text(SupportReturnsStrings.journey),
                          ),
                          OutlinedButton.icon(
                            onPressed: onOpenOrder,
                            icon: const Icon(
                              Icons.inventory_2_outlined,
                              size: 16,
                            ),
                            label: const Text(SupportReturnsStrings.order),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: handoffCard),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(flex: 2, child: milestonesCard),
                          ],
                        )
                      else ...[
                        handoffCard,
                        milestonesCard,
                      ],
                      _section(
                        SupportReturnsStrings.disputeSubject,
                        icon: Icons.gavel_rounded,
                        trailing: record.disputes.isEmpty
                            ? null
                            : SupportWorkTag(
                                label: '${record.disputes.length}',
                                foreground: record.openDisputes.isNotEmpty
                                    ? SupportWorkColors.warning
                                    : SupportWorkColors.textSecondary,
                                background: record.openDisputes.isNotEmpty
                                    ? SupportWorkColors.warningSoft
                                    : SupportWorkColors.neutralSoft,
                                border: record.openDisputes.isNotEmpty
                                    ? SupportWorkColors.warningBorder
                                    : SupportWorkColors.neutralBorder,
                              ),
                        children: [
                          if (record.disputes.isEmpty)
                            Text(
                              SupportReturnsStrings.noDisputes,
                              style: SupportWorkText.sans(
                                fontSize: 13,
                                color: SupportWorkColors.textSecondary,
                              ),
                            )
                          else
                            for (final ticket in record.disputes)
                              _ticketCard(
                                key: ValueKey('return-dispute-${ticket.id}'),
                                icon: ticket.status.isClosed
                                    ? Icons.task_alt_rounded
                                    : Icons.forum_outlined,
                                iconColor: ticket.status.isClosed
                                    ? SupportWorkColors.success
                                    : SupportWorkColors.warning,
                                title: ticket.message,
                                subtitle:
                                    '${SupportTicketUi.statusLabel(ticket.status)} · '
                                    '${ticket.requesterRole == 'driver' ? SupportReturnsStrings.driver : SupportReturnsStrings.customer}'
                                    '${ticket.requesterName == null ? '' : ' · ${ticket.requesterName}'}',
                                onTap: () => onOpenTicket(ticket),
                              ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: SupportOrderProofs(
                          includeReturnEvidence: true,
                          key: ValueKey('${mission.id}:${mission.updatedAt}'),
                          orderId: record.order.id,
                          repository: proofRepository,
                        ),
                      ),
                      if (record.relatedTickets.isNotEmpty)
                        _section(
                          SupportReturnsStrings.relatedTickets,
                          icon: Icons.confirmation_number_outlined,
                          children: [
                            for (final ticket in record.relatedTickets)
                              _ticketCard(
                                icon: Icons.forum_outlined,
                                iconColor: SupportWorkColors.cyan,
                                title: ticket.subject,
                                subtitle: SupportTicketUi.statusLabel(
                                  ticket.status,
                                ),
                                onTap: () => onOpenTicket(ticket),
                              ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    String title, {
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    padding: const EdgeInsets.all(AppSpacing.md + 2),
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      border: Border.all(color: SupportWorkColors.border),
      boxShadow: SupportWorkColors.cardShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: SupportWorkColors.cyan),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: SupportWorkText.sans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.text,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: SupportWorkColors.border),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );

  Widget _factGrid(List<(String, String?, bool)> items) => Wrap(
    spacing: AppSpacing.lg,
    runSpacing: AppSpacing.sm,
    children: [
      for (final (label, value, mono) in items)
        SizedBox(
          width: 175,
          child: _fact(label, value, mono: mono),
        ),
    ],
  );

  Widget _fact(String label, String? value, {bool mono = false}) {
    final hasValue = value?.trim().isNotEmpty == true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: SupportWorkText.sans(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: SupportWorkColors.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            hasValue ? value! : SupportReturnsStrings.unrecorded,
            style: mono
                ? SupportWorkText.mono(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  )
                : SupportWorkText.sans(
                    fontSize: 13,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                    color: hasValue
                        ? SupportWorkColors.text
                        : SupportWorkColors.textMuted,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _timelineRow({
    required String label,
    required String? time,
    required bool done,
    required bool isLast,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 20,
        child: Column(
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: done
                    ? SupportWorkColors.cyan
                    : SupportWorkColors.borderStrong,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 1.5,
                height: 28,
                color: done
                    ? SupportWorkColors.cyanBorder
                    : SupportWorkColors.border,
              ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: done
                      ? SupportWorkColors.text
                      : SupportWorkColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                time ?? SupportReturnsStrings.unrecorded,
                style: SupportWorkText.mono(
                  fontSize: 11.5,
                  color: done
                      ? SupportWorkColors.textSecondary
                      : SupportWorkColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _ticketCard({
    Key? key,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: SupportWorkColors.bgPage,
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        side: BorderSide(color: SupportWorkColors.border),
      ),
      child: InkWell(
        key: key,
        borderRadius: SupportWorkRadius.controlBorder,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.open_in_new_rounded,
                size: 16,
                color: SupportWorkColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

({Color fg, Color bg, Color border}) _statusColors(OrderReturnStatus status) =>
    switch (status) {
      OrderReturnStatus.returned => (
        fg: SupportWorkColors.success,
        bg: SupportWorkColors.successSoft,
        border: SupportWorkColors.successBorder,
      ),
      OrderReturnStatus.cancelled => (
        fg: SupportWorkColors.error,
        bg: SupportWorkColors.errorSoft,
        border: SupportWorkColors.errorBorder,
      ),
      OrderReturnStatus.approved || OrderReturnStatus.returning => (
        fg: SupportWorkColors.cyan,
        bg: SupportWorkColors.cyanSoft,
        border: SupportWorkColors.cyanBorder,
      ),
    };
