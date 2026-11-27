import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';

class SupportWorkCaseHeader extends StatelessWidget {
  const SupportWorkCaseHeader({
    required this.ticket,
    required this.showContext,
    required this.onToggleContext,
    required this.actions,
    super.key,
  });

  final SupportTicket ticket;
  final bool showContext;
  final VoidCallback onToggleContext;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final orderId = ticket.orderId;
    final reference = orderId == null
        ? ticket.requesterName ??
              SupportTicketUi.requesterRoleLabel(ticket.requesterRole)
        : ticket.trackingCode ?? '#${SupportTicketUi.shortId(orderId)}';
    final label = showContext
        ? SupportTicketStrings.backToChat
        : orderId == null
        ? SupportTicketStrings.caseInfo
        : SupportTicketStrings.viewOrder;
    final icon = showContext
        ? Icons.forum_outlined
        : Icons.receipt_long_outlined;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SoftMinimalismColors.surface,
        border: Border(bottom: BorderSide(color: SoftMinimalismColors.outline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final compact = constraints.maxWidth < 520 * scale;
            const buttonKey = Key('support-work-case-context');
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.subject,
                        key: const Key('support-work-case-title'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        reference,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: SoftMinimalismColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (compact)
                  IconButton(
                    key: buttonKey,
                    onPressed: onToggleContext,
                    tooltip: label,
                    icon: Icon(icon, size: 20),
                  )
                else
                  OutlinedButton.icon(
                    key: buttonKey,
                    onPressed: onToggleContext,
                    icon: Icon(icon, size: 18),
                    label: Text(label),
                  ),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}
