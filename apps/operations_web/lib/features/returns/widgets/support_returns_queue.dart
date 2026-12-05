import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_return_record.dart';
import '../constants/support_returns_strings.dart';

class SupportReturnsQueue extends StatelessWidget {
  const SupportReturnsQueue({
    required this.records,
    required this.selectedId,
    required this.onSelect,
    super.key,
  });
  final List<SupportReturnRecord> records;
  final String? selectedId;
  final ValueChanged<SupportReturnRecord> onSelect;

  @override
  Widget build(BuildContext context) => ListView.separated(
    key: const PageStorageKey('return-orders-queue'),
    padding: const EdgeInsets.all(AppSpacing.sm),
    itemCount: records.length,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
    itemBuilder: (_, index) {
      final item = records[index];
      final selected = item.mission.id == selectedId;
      final disputed = item.openDisputes.isNotEmpty;
      return Material(
        color: selected
            ? ReviewHudColors.surfaceHover
            : ReviewHudColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.md,
          side: BorderSide(
            color: selected
                ? ReviewHudColors.cyan
                : ReviewHudColors.borderSubtle,
          ),
        ),
        child: InkWell(
          key: ValueKey('return-row-${item.mission.id}'),
          borderRadius: AppRadius.md,
          onTap: () => onSelect(item),
          child: Semantics(
            selected: selected,
            button: true,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.order.trackingCode,
                          style: AppTextStyles.headingSmall.copyWith(
                            color: ReviewHudColors.text,
                          ),
                        ),
                      ),
                      if (disputed)
                        const Icon(
                          Icons.report_problem_outlined,
                          color: ReviewHudColors.amber,
                          size: 20,
                        ),
                      const SizedBox(width: AppSpacing.sm),
                      const Icon(Icons.chevron_right_rounded, size: 20),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        SupportOrderUi.statusLabel(
                          item.mission.status == OrderReturnStatus.approved
                              ? 'return_approved'
                              : item.mission.status.name,
                        ),
                        style: const TextStyle(color: ReviewHudColors.cyan),
                      ),
                      if (disputed)
                        Text(
                          SupportReturnsStrings.openCount(
                            item.openDisputes.length,
                          ),
                          style: const TextStyle(color: ReviewHudColors.amber),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    item.mission.destinationAddress,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    item.driverName ?? SupportReturnsStrings.unknownDriver,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    SupportOrderUi.formatDateTime(item.mission.updatedAt),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
