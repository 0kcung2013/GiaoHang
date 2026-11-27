import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/journey_palette.dart';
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
    final dateLabel = '${date.day}/${date.month}';

    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: selected
              ? JourneyPalette.accentSoft
              : JourneyPalette.workspaceBg,
          borderRadius: AppRadius.md,
          child: InkWell(
            key: ValueKey('journey-order-${item.order.id}'),
            borderRadius: AppRadius.md,
            hoverColor: JourneyPalette.cardHover,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: AppRadius.md,
                border: Border.all(
                  color: selected
                      ? JourneyPalette.accentBorder
                      : JourneyPalette.cardBorder,
                  width: selected ? 1.2 : 1,
                ),
              ),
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
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: JourneyPalette.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dateLabel,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11,
                          color: JourneyPalette.inkMuted,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _RouteStop(
                    icon: Icons.trip_origin,
                    address: item.order.pickupAddress,
                    color: JourneyPalette.infoText,
                  ),
                  _RouteStop(
                    icon: Icons.location_on_outlined,
                    address: item.order.deliveryAddress,
                    color: JourneyPalette.accent,
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: JourneyStatus(status: item.order.status),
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

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.icon,
    required this.address,
    required this.color,
  });
  final IconData icon;
  final String address;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 7),
      Expanded(
        child: Tooltip(
          message: address,
          child: Text(
            address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: JourneyPalette.inkSecondary,
            ),
          ),
        ),
      ),
    ],
  );
}
