import 'package:flutter/material.dart';

import '../../support_orders/models/support_order.dart';
import '../../support_orders/utils/support_order_ui.dart';
import 'support_work_theme.dart';

class SupportCaseJourneyTimeline extends StatelessWidget {
  const SupportCaseJourneyTimeline({
    required this.future,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final Future<List<SupportOrderStatusLog>> future;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  static const _title = 'Mốc trạng thái';
  static const _latest = 'Mới nhất';
  static const _empty = 'Đơn chưa có mốc trạng thái.';
  static const _error = 'Chưa tải được mốc trạng thái.';

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      border: Border.all(color: SupportWorkColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Semantics(
            header: true,
            child: Text(
              _title,
              style: SupportWorkText.sans(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const Divider(height: 1, color: SupportWorkColors.border),
        FutureBuilder<List<SupportOrderStatusLog>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _message(_error, color: SupportWorkColors.error);
            }
            final logs = snapshot.data;
            if (logs == null) {
              return const LinearProgressIndicator(
                minHeight: 2,
                color: SupportWorkColors.cyan,
                backgroundColor: SupportWorkColors.border,
              );
            }
            if (logs.isEmpty) return _message(_empty);
            var latestIndex = 0;
            for (var i = 1; i < logs.length; i++) {
              if (logs[i].createdAt.isAfter(logs[latestIndex].createdAt)) {
                latestIndex = i;
              }
            }
            return Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  for (var i = 0; i < logs.length; i++)
                    _TimelineRow(
                      log: logs[i],
                      isLatest: i == latestIndex,
                      selected: selected == logs[i].createdAt,
                      onTap: () => onSelect(logs[i].createdAt),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );

  Widget _message(
    String message, {
    Color color = SupportWorkColors.textSecondary,
  }) => Padding(
    padding: const EdgeInsets.all(14),
    child: Text(message, style: SupportWorkText.sans(color: color)),
  );
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.log,
    required this.isLatest,
    required this.selected,
    required this.onTap,
  });

  final SupportOrderStatusLog log;
  final bool isLatest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFFC2410C);
    final color = selected ? activeColor : const Color(0xFF0369A1);
    final highlighted = selected || isLatest;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? const Color(0xFFFFF1E8)
            : isLatest
            ? SupportWorkColors.selectedRow
            : Colors.transparent,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          hoverColor: SupportWorkColors.panelElevated,
          focusColor: SupportWorkColors.cyanSoft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Icon(
                    highlighted
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 15,
                    color: highlighted ? color : SupportWorkColors.textMuted,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        log.displayTitle ??
                            SupportOrderUi.statusLabel(log.status),
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: highlighted
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          Text(
                            SupportOrderUi.formatDateTime(log.createdAt),
                            style: SupportWorkText.mono(fontSize: 11.5),
                          ),
                          if (isLatest)
                            Text(
                              SupportCaseJourneyTimeline._latest,
                              style: SupportWorkText.sans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
