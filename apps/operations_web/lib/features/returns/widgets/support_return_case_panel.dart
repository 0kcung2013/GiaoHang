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
    return ColoredBox(
      color: SupportWorkColors.bgPage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: SupportWorkColors.panel,
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                const SupportWorkIconBadge(
                  icon: Icons.assignment_return_outlined,
                  size: 32,
                  iconSize: 16,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    record.order.trackingCode,
                    style: SupportWorkText.mono(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SupportReturnProgress(mission: mission),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    key: const Key('create-return-dispute'),
                    onPressed: onCreateDispute,
                    icon: const Icon(Icons.add_comment_outlined, size: 18),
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
                      Text(
                        SupportReturnsStrings.noDisputes,
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          color: SupportWorkColors.textSecondary,
                        ),
                      )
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
                                ? SupportWorkColors.success
                                : SupportWorkColors.warning,
                          ),
                          title: Text(
                            ticket.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: SupportWorkText.sans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: SupportWorkColors.text,
                            ),
                          ),
                          subtitle: Text(
                            '${SupportTicketUi.statusLabel(ticket.status)} · ${ticket.requesterRole == 'driver' ? SupportReturnsStrings.driver : SupportReturnsStrings.customer}${ticket.requesterName == null ? '' : ' · ${ticket.requesterName}'}',
                            style: SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                            color: SupportWorkColors.textMuted,
                          ),
                          onTap: () => onOpenTicket(ticket),
                        ),
                  ]),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: SupportWorkColors.panel,
                      borderRadius: SupportWorkRadius.modalBorder,
                      border: Border.all(color: SupportWorkColors.border),
                      boxShadow: SupportWorkColors.cardShadow,
                    ),
                    child: SupportOrderProofs(
                      includeReturnEvidence: true,
                      key: ValueKey('${mission.id}:${mission.updatedAt}'),
                      orderId: record.order.id,
                      repository: proofRepository,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (record.relatedTickets.isNotEmpty)
                    _section(SupportReturnsStrings.relatedTickets, [
                      for (final ticket in record.relatedTickets)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.forum_outlined,
                            color: SupportWorkColors.cyan,
                          ),
                          title: Text(
                            ticket.subject,
                            style: SupportWorkText.sans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: SupportWorkColors.text,
                            ),
                          ),
                          subtitle: Text(
                            SupportTicketUi.statusLabel(ticket.status),
                            style: SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                            color: SupportWorkColors.textMuted,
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

  Widget _section(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      border: Border.all(color: SupportWorkColors.border),
      boxShadow: SupportWorkColors.cardShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: SupportWorkText.sans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: SupportWorkColors.text,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Divider(height: 1, color: SupportWorkColors.border),
        const SizedBox(height: AppSpacing.sm),
        ...children,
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
          style: SupportWorkText.sans(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: SupportWorkColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value?.trim().isNotEmpty == true
              ? value!
              : SupportReturnsStrings.unrecorded,
          style: SupportWorkText.sans(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: SupportWorkColors.text,
          ),
        ),
      ],
    ),
  );
}
