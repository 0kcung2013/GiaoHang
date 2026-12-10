import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../models/archived_journey_order.dart';
import 'journey_status.dart';

class JourneyOrderCard extends StatelessWidget {
  const JourneyOrderCard({
    required this.item,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ArchivedJourneyOrder item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = item.archive.lastDay;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Material(
          color: selected
              ? SupportWorkColors.selectedRow
              : SupportWorkColors.panel,
          borderRadius: SupportWorkRadius.controlBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('journey-order-${item.order.id}'),
            borderRadius: SupportWorkRadius.controlBorder,
            hoverColor: SupportWorkColors.panelElevated,
            focusColor: SupportWorkColors.cyanSoft,
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(
                  color: selected
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.border,
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedContainer(
                      duration: supportWorkMotion(context, 120),
                      width: 3,
                      color: selected
                          ? SupportWorkColors.cyan
                          : Colors.transparent,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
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
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? SupportWorkColors.cyan
                                          : SupportWorkColors.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dateLabel,
                                  style: SupportWorkText.mono(
                                    fontSize: 11.5,
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _RouteStop(
                              icon: CupertinoIcons.cube_box,
                              iconColor: SupportWorkColors.success,
                              address: item.order.pickupAddress,
                            ),
                            const SizedBox(height: 2),
                            _RouteStop(
                              icon: CupertinoIcons.flag,
                              iconColor: SupportWorkColors.error,
                              address: item.order.deliveryAddress,
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  JourneyStatus(status: item.order.status),
                                  if (item.archive.chunks > 0)
                                    Text(
                                      '${item.archive.chunks} đoạn GPS',
                                      style: SupportWorkText.mono(
                                        fontSize: 11,
                                        color: SupportWorkColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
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
      ),
    );
  }
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.icon,
    required this.iconColor,
    required this.address,
  });
  final IconData icon;
  final Color iconColor;
  final String address;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 12.5, color: iconColor),
      const SizedBox(width: 6),
      Expanded(
        child: Tooltip(
          message: address,
          child: Text(
            address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SupportWorkText.sans(
              fontSize: 12,
              color: SupportWorkColors.textSecondary,
            ),
          ),
        ),
      ),
    ],
  );
}
