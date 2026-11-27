import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../widgets/driver_stitch_style.dart';

import '../utils/driver_orders_strings.dart';

class DriverOrdersOverview extends StatelessWidget {
  const DriverOrdersOverview({
    super.key,
    required this.isAvailable,
    required this.hasActiveOrder,
  });

  final bool isAvailable;
  final bool hasActiveOrder;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = hasActiveOrder
        ? (Icons.local_shipping_rounded, DriverOrdersStrings.activeStatus)
        : isAvailable
        ? (Icons.wifi_rounded, DriverOrdersStrings.availableStatus)
        : (Icons.wifi_off_rounded, DriverOrdersStrings.pausedStatus);
    return Container(
      key: const ValueKey('driver_orders_overview_card'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.full,
        border: Border.all(color: DriverStitchStyle.tint),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: hasActiveOrder
                ? DriverStitchStyle.accentInk
                : isAvailable
                ? DriverStitchStyle.success
                : DriverStitchStyle.secondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label, style: DriverStitchStyle.small)),
        ],
      ),
    );
  }
}
