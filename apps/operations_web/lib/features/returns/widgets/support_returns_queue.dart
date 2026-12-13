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
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (_, index) {
      final item = records[index];
      final selected = item.mission.id == selectedId;
      final disputed = item.openDisputes.isNotEmpty;
      final statusTone = _statusColors(item.mission.status);
      final accentBar = disputed ? SupportWorkColors.warning : statusTone.fg;
      final receiver = item.mission.receiverName?.trim();

      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.modalBorder,
          boxShadow: selected ? null : SupportWorkColors.cardShadow,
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
                  : (disputed
                      ? SupportWorkColors.warningBorder
                      : SupportWorkColors.border),
              width: selected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('return-row-${item.mission.id}'),
            borderRadius: SupportWorkRadius.modalBorder,
            onTap: () => onSelect(item),
            child: Semantics(
              selected: selected,
              button: true,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: accentBar),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.order.trackingCode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SupportWorkText.mono(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: SupportWorkColors.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                SupportWorkTag(
                                  label: SupportOrderUi.statusLabel(
                                    item.mission.status ==
                                            OrderReturnStatus.approved
                                        ? 'return_approved'
                                        : item.mission.status.name,
                                  ),
                                  foreground: statusTone.fg,
                                  background: statusTone.bg,
                                  border: statusTone.border,
                                  dot: true,
                                ),
                              ],
                            ),
                            if (disputed) ...[
                              const SizedBox(height: 6),
                              SupportWorkTag(
                                label: SupportReturnsStrings.openCount(
                                  item.openDisputes.length,
                                ),
                                icon: Icons.report_problem_outlined,
                                foreground: SupportWorkColors.warning,
                                background: SupportWorkColors.warningSoft,
                                border: SupportWorkColors.warningBorder,
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    item.mission.destinationAddress,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: SupportWorkText.sans(
                                      fontSize: 12.5,
                                      color: SupportWorkColors.textSecondary,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(
                              height: 1,
                              color: SupportWorkColors.border,
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                const Icon(
                                  Icons.local_shipping_outlined,
                                  size: 14,
                                  color: SupportWorkColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    item.driverName ??
                                        SupportReturnsStrings.unknownDriver,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SupportWorkText.sans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: item.driverName == null
                                          ? SupportWorkColors.textMuted
                                          : SupportWorkColors.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  SupportOrderUi.formatDateTime(
                                    item.mission.updatedAt,
                                  ),
                                  style: SupportWorkText.mono(
                                    fontSize: 11,
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            if (receiver != null && receiver.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.how_to_reg_outlined,
                                    size: 14,
                                    color: SupportWorkColors.success,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      'Người nhận: $receiver',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SupportWorkText.sans(
                                        fontSize: 11.5,
                                        color: SupportWorkColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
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
