import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../driver_home_strings.dart';

class DriverHomeBanner extends StatelessWidget {
  const DriverHomeBanner({super.key, required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    final canOpenMenu = scaffold?.hasDrawer ?? false;
    final label = isOnline
        ? DriverHomeStrings.bannerOnlineSubtitle
        : DriverHomeStrings.bannerOfflineSubtitle;

    return Material(
      color: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.lg,
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: canOpenMenu ? scaffold!.openDrawer : null,
        borderRadius: AppRadius.lg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Container(
                width: AppSpacing.xl3,
                height: AppSpacing.xl3,
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.success.withValues(alpha: 0.12)
                      : AppColors.bgLight,
                  borderRadius: AppRadius.md,
                ),
                child: Icon(
                  isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  color: isOnline ? AppColors.primary : AppColors.textSecondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (canOpenMenu) ...[
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
