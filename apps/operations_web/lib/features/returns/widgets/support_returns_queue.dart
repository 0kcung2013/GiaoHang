import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../constants/support_returns_strings.dart';
import '../models/support_return_record.dart';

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
    padding: const EdgeInsets.all(AppSpacing.md),
    itemCount: records.length,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
    itemBuilder: (_, index) {
      final item = records[index];
      final selected = item.mission.id == selectedId;
      final disputed = item.openDisputes.isNotEmpty;
      final statusTone = _statusColors(item.mission.status);
      return DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: SupportWorkRadius.modalBorder,
          boxShadow: SupportWorkColors.cardShadow,
        ),
        child: Material(
          color: selected
              ? SupportWorkColors.selectedRow
              : SupportWorkColors.panel,
          shape: RoundedRectangleBorder(
            borderRadius: SupportWorkRadius.modalBorder,
            side: BorderSide(
              color: selected
                  ? SupportWorkColors.cyan
                  : SupportWorkColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            key: ValueKey('return-row-${item.mission.id}'),
            borderRadius: SupportWorkRadius.modalBorder,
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
                            style: SupportWorkText.mono(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            ),
                          ),
                        ),
                        if (disputed)
                          const Icon(
                            Icons.report_problem_outlined,
                            color: SupportWorkColors.warning,
                            size: 18,
                          ),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: SupportWorkColors.textMuted,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        SupportWorkTag(
                          label: SupportOrderUi.statusLabel(
                            item.mission.status == OrderReturnStatus.approved
                                ? 'return_approved'
                                : item.mission.status.name,
                          ),
                          foreground: statusTone.fg,
                          background: statusTone.bg,
                          border: statusTone.border,
                        ),
                        if (disputed)
                          SupportWorkTag(
                            label: SupportReturnsStrings.openCount(
                              item.openDisputes.length,
                            ),
                            foreground: SupportWorkColors.warning,
                            background: SupportWorkColors.warningSoft,
                            border: SupportWorkColors.warningBorder,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      item.mission.destinationAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      item.driverName ?? SupportReturnsStrings.unknownDriver,
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      SupportOrderUi.formatDateTime(item.mission.updatedAt),
                      style: SupportWorkText.mono(
                        fontSize: 11.5,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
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
