import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/utils/support_ticket_ui.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_orders/widgets/support_order_proofs.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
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
    return ColoredBox(
      color: ReviewHudColors.surfaceSubtle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.assignment_return_outlined,
                  color: ReviewHudColors.cyan,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    record.order.trackingCode,
                    style: AppTextStyles.headingSmall.copyWith(
                      color: ReviewHudColors.text,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: SupportReturnsStrings.close,
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: ReviewHudColors.borderSubtle),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey('return-detail-${mission.id}'),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SupportReturnProgress(mission: mission),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    key: const Key('create-return-dispute'),
                    onPressed: onCreateDispute,
                    icon: const Icon(Icons.add_comment_outlined),
                    label: const Text(SupportReturnsStrings.createDispute),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onOpenRisk,
                        icon: const Icon(Icons.shield_outlined, size: 18),
                        label: const Text(SupportReturnsStrings.relatedRisk),
                      ),
                      OutlinedButton.icon(
                        onPressed: onOpenJourney,
                        icon: const Icon(Icons.route_outlined, size: 18),
                        label: const Text(SupportReturnsStrings.journey),
                      ),
                      OutlinedButton.icon(
                        onPressed: onOpenOrder,
                        icon: const Icon(Icons.inventory_2_outlined, size: 18),
                        label: const Text(SupportReturnsStrings.order),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _section(SupportReturnsStrings.disputeSubject, [
                    if (record.disputes.isEmpty)
                      const Text(SupportReturnsStrings.noDisputes)
                    else
                      for (final ticket in record.disputes)
                        ListTile(
                          key: ValueKey('return-dispute-${ticket.id}'),
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            ticket.status.isClosed
                                ? Icons.task_alt_rounded
                                : Icons.forum_outlined,
                            color: ticket.status.isClosed
                                ? ReviewHudColors.emerald
                                : ReviewHudColors.amber,
                          ),
                          title: Text(
                            ticket.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${SupportTicketUi.statusLabel(ticket.status)} · ${ticket.requesterRole == 'driver' ? SupportReturnsStrings.driver : SupportReturnsStrings.customer}${ticket.requesterName == null ? '' : ' · ${ticket.requesterName}'}',
                          ),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                          ),
                          onTap: () => onOpenTicket(ticket),
                        ),
                  ]),
                  SupportOrderProofs(
                    includeReturnEvidence: true,
                    key: ValueKey('${mission.id}:${mission.updatedAt}'),
                    orderId: record.order.id,
                    repository: proofRepository,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (record.relatedTickets.isNotEmpty)
                    _section(SupportReturnsStrings.relatedTickets, [
                      for (final ticket in record.relatedTickets)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.forum_outlined),
                          title: Text(ticket.subject),
                          subtitle: Text(
                            SupportTicketUi.statusLabel(ticket.status),
                          ),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                          ),
                          onTap: () => onOpenTicket(ticket),
                        ),
                    ]),
                  _section(SupportReturnsStrings.handoff, [
                    _fact(
                      SupportReturnsStrings.returnDriver,
                      record.driverName,
                    ),
                    _fact(SupportReturnsStrings.receiver, mission.receiverName),
                    _fact(
                      SupportReturnsStrings.instruction,
                      mission.instruction,
                    ),
                    _fact(
                      SupportReturnsStrings.driverEarning,
                      formatVnd(mission.driverReturnEarning),
                    ),
                    _fact(
                      SupportReturnsStrings.customerCharge,
                      formatVnd(mission.customerReturnCharge),
                    ),
                  ]),
                  _section(SupportReturnsStrings.milestones, [
                    _fact(
                      SupportReturnsStrings.approvedAt,
                      SupportOrderUi.formatDateTime(mission.approvedAt),
                    ),
                    _fact(
                      SupportReturnsStrings.startedAt,
                      mission.startedAt == null
                          ? null
                          : SupportOrderUi.formatDateTime(mission.startedAt!),
                    ),
                    _fact(
                      SupportReturnsStrings.returnedAt,
                      mission.returnedAt == null
                          ? null
                          : SupportOrderUi.formatDateTime(mission.returnedAt!),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppTextStyles.labelLarge.copyWith(color: ReviewHudColors.text),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...children,
        const SizedBox(height: AppSpacing.sm),
        const Divider(height: 1, color: ReviewHudColors.borderSubtle),
      ],
    ),
  );

  Widget _fact(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: ReviewHudColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value?.trim().isNotEmpty == true
              ? value!
              : SupportReturnsStrings.unrecorded,
          style: AppTextStyles.bodyMedium.copyWith(color: ReviewHudColors.text),
        ),
      ],
    ),
  );
}
