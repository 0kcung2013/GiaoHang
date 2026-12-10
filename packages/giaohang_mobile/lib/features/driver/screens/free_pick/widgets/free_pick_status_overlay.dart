import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';

import '../free_pick_strings.dart';
import '../utils/free_pick_radius.dart';

class FreePickStatusOverlay extends StatelessWidget {
  const FreePickStatusOverlay({
    super.key,
    required this.count,
    required this.isLoading,
    required this.isEnabled,
    required this.radiusMeters,
    this.minimumRadiusMeters = freePickDefaultRadiusMeters,
    this.disabledMessage,
    this.error,
  });

  final int count;
  final bool isLoading;
  final bool isEnabled;
  final double radiusMeters;
  final double minimumRadiusMeters;
  final String? disabledMessage;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = error != null
        ? (Icons.error_outline_rounded, error!, DriverColors.error)
        : !isEnabled
        ? (
            Icons.lock_outline_rounded,
            disabledMessage ?? FreePickStrings.disabledDefault,
            DriverColors.warning,
          )
        : isLoading
        ? (
            Icons.search_rounded,
            FreePickStrings.loadingWithinRadius(radiusMeters),
            DriverColors.info,
          )
        : radiusMeters <= minimumRadiusMeters
        ? (
            Icons.radar_rounded,
            FreePickStrings.radiusBadge(radiusMeters),
            DriverColors.info,
          )
        : (
            Icons.inventory_2_rounded,
            FreePickStrings.manualOrderCount(count, radiusMeters),
            DriverColors.success,
          );

    return Container(
      constraints: const BoxConstraints(maxWidth: 330),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: DriverColors.bgCard.withValues(alpha: 0.96),
        borderRadius: DriverRadius.full,
        border: Border.all(color: color.withValues(alpha: 0.24)),
        boxShadow: AppShadow.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: DriverColors.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
