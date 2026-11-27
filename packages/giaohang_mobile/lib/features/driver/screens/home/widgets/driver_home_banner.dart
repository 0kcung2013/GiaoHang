import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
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
      color: DriverColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: DriverRadius.lg,
        side: BorderSide(color: DriverColors.border),
      ),
      child: InkWell(
        onTap: canOpenMenu ? scaffold!.openDrawer : null,
        borderRadius: DriverRadius.lg,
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
                      ? DriverColors.success.withValues(alpha: 0.12)
                      : DriverColors.bgLight,
                  borderRadius: DriverRadius.md,
                ),
                child: Icon(
                  isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  color: isOnline
                      ? DriverColors.primary
                      : DriverColors.textSecondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: DriverColors.primary,
                  ),
                ),
              ),
              if (canOpenMenu) ...[
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: DriverColors.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
