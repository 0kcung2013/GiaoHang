import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/models/support_order.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../constants/journey_strings.dart';

class JourneyEvents extends StatelessWidget {
  const JourneyEvents({
    required this.future,
    required this.onRetry,
    this.onSelectTime,
    this.selectedTime,
    super.key,
  });
  final Future<List<SupportOrderStatusLog>> future;
  final VoidCallback onRetry;
  final ValueChanged<DateTime>? onSelectTime;
  final DateTime? selectedTime;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(
              CupertinoIcons.time,
              size: 15,
              color: SupportWorkColors.cyan,
            ),
            const SizedBox(width: 6),
            Text(
              'Mốc trạng thái',
              style: SupportWorkText.sans(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: SupportWorkColors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<SupportOrderStatusLog>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator(
                minHeight: 2,
                color: SupportWorkColors.cyan,
                backgroundColor: SupportWorkColors.border,
              );
            }
            if (snapshot.hasError) {
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SupportWorkColors.errorSoft,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.errorBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        JourneyStrings.eventsError,
                        style: SupportWorkText.sans(
                          fontSize: 12.5,
                          color: SupportWorkColors.error,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onRetry,
                      child: const Text(JourneyStrings.retry),
                    ),
                  ],
                ),
              );
            }
            final events = snapshot.data!;
            if (events.isEmpty) {
              return Text(
                JourneyStrings.eventsEmpty,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  color: SupportWorkColors.textSecondary,
                ),
              );
            }
            var latestIndex = 0;
            for (var i = 1; i < events.length; i++) {
              if (events[i].createdAt.isAfter(events[latestIndex].createdAt)) {
                latestIndex = i;
              }
            }
            return Column(
              children: [
                for (var i = 0; i < events.length; i++)
                  _EventTimelineItem(
                    event: events[i],
                    isLatest: i == latestIndex,
                    isLast: i == events.length - 1,
                    selected: selectedTime == events[i].createdAt,
                    onTap: onSelectTime == null
                        ? null
                        : () => onSelectTime!(events[i].createdAt),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _EventTimelineItem extends StatelessWidget {
  const _EventTimelineItem({
    required this.event,
    required this.isLatest,
    required this.isLast,
    required this.selected,
    required this.onTap,
  });

  final SupportOrderStatusLog event;
  final bool isLatest;
  final bool isLast;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final highlight = isLatest || selected;
    return Material(
      color: selected ? SupportWorkColors.panelElevated : Colors.transparent,
      borderRadius: SupportWorkRadius.controlBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: SupportWorkRadius.controlBorder,
        hoverColor: SupportWorkColors.panelElevated,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 18,
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: highlight
                              ? SupportWorkColors.cyan
                              : SupportWorkColors.panel,
                          border: Border.all(
                            color: highlight
                                ? SupportWorkColors.cyan
                                : SupportWorkColors.borderStrong,
                            width: highlight ? 2 : 1.5,
                          ),
                          boxShadow: highlight
                              ? const [
                                  BoxShadow(
                                    color: SupportWorkColors.cyanGlow,
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: SupportWorkColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                event.displayTitle ??
                                    SupportOrderUi.statusLabel(event.status),
                                style: SupportWorkText.sans(
                                  fontSize: 13,
                                  fontWeight: highlight
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: highlight
                                      ? SupportWorkColors.cyan
                                      : SupportWorkColors.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              SupportOrderUi.formatDateTime(event.createdAt),
                              textAlign: TextAlign.right,
                              style: SupportWorkText.mono(
                                fontSize: 11.5,
                                color: highlight
                                    ? SupportWorkColors.cyan
                                    : SupportWorkColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (event.displayDescription?.isNotEmpty == true) ...[
                          const SizedBox(height: 2),
                          Text(
                            event.displayDescription!,
                            style: SupportWorkText.sans(
                              fontSize: 12,
                              color: SupportWorkColors.textSecondary,
                            ),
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
    );
  }
}
