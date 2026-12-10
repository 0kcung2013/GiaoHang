import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../support_review_labels.dart';
import '../support_review_repository.dart';
import 'review_ops_style.dart';

class ReviewQueueCard extends StatelessWidget {
  const ReviewQueueCard({
    required this.row,
    required this.selected,
    required this.onOpen,
    super.key,
  });

  final ReviewRow row;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final rating = (row['rating'] as num?)?.toInt() ?? 1;
    final trackingCode = (row['tracking_code'] as String?)?.trim();
    final displayCode = trackingCode?.isNotEmpty == true ? trackingCode! : '—';
    final state = row['state'] as String?;
    final appealState = row['appeal_state'] as String?;
    final isClosed = state == 'closed';
    final starStyle = reviewStarStyle(rating);
    final statusStyle = reviewStateStyle(state, appealState);
    final statusLabel =
        reviewAppeals[appealState] ?? reviewStates[state] ?? '—';
    final senderName = (row['sender_name'] as String?)?.trim();
    final comment = (row['comment'] as String?)?.trim();
    final sla = reviewSlaElapsed(row['created_at'], isClosed: isClosed);

    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
        child: Material(
          color: selected
              ? SupportWorkColors.selectedRow
              : SupportWorkColors.panel,
          borderRadius: SupportWorkRadius.modalBorder,
          child: InkWell(
            borderRadius: SupportWorkRadius.modalBorder,
            hoverColor: selected
                ? SupportWorkColors.selectedRow
                : SupportWorkColors.panelElevated,
            onTap: onOpen,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: SupportWorkRadius.modalBorder,
                border: Border.all(
                  color: selected
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.border,
                  width: selected ? 1.5 : 1,
                ),
                boxShadow: selected ? null : SupportWorkColors.cardShadow,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: starStyle.bg,
                          borderRadius: SupportWorkRadius.pillBorder,
                          border: Border.all(color: starStyle.border),
                        ),
                        child: Text(
                          '$rating★',
                          style: SupportWorkText.sans(
                            fontSize: 11,
                            color: starStyle.fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          displayCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: reviewMonoStyle(
                            fontSize: 12,
                            color: selected
                                ? SupportWorkColors.cyan
                                : SupportWorkColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        sla.label,
                        style: SupportWorkText.mono(
                          fontSize: 11,
                          color: sla.urgent
                              ? SupportWorkColors.error
                              : SupportWorkColors.textMuted,
                          fontWeight: sla.urgent
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          senderName?.isNotEmpty == true
                              ? senderName!
                              : (reviewDirections[row['direction']] ??
                                    'Khách hàng'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SupportWorkText.sans(
                            color: SupportWorkColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusStyle.bg,
                          borderRadius: SupportWorkRadius.pillBorder,
                          border: Border.all(color: statusStyle.border),
                        ),
                        child: Text(
                          statusLabel,
                          style: SupportWorkText.sans(
                            fontSize: 10.5,
                            color: statusStyle.fg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    comment?.isNotEmpty == true
                        ? comment!
                        : 'Không có nhận xét',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      color: SupportWorkColors.textSecondary,
                      fontSize: 12,
                    ),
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
