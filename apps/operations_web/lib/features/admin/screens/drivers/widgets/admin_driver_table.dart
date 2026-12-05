import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_strings.dart';
import '../../../widgets/admin_surface.dart';

class AdminDriverTable extends StatelessWidget {
  const AdminDriverTable({
    super.key,
    required this.drivers,
    required this.onOpen,
  });
  final List<DriverModel> drivers;
  final ValueChanged<DriverModel> onOpen;

  Color _statusTone(String status, bool isDark) => switch (status) {
    'approved' => isDark ? ReviewHudColors.emerald : AppColors.success,
    'rejected' => isDark ? ReviewHudColors.red : AppColors.error,
    _ => isDark ? ReviewHudColors.amber : AppColors.warning,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        AdminSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var index = 0; index < drivers.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    color: isDark
                        ? ReviewHudColors.borderSubtle
                        : AppColors.border,
                  ),
                _row(drivers[index], isDark),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(DriverModel driver, bool isDark) {
    final tone = _statusTone(driver.approvalStatus, isDark);
    final muted = isDark
        ? ReviewHudColors.textSecondary
        : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onOpen(driver),
        hoverColor: isDark ? ReviewHudColors.cyan.withValues(alpha: 0.06) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? ReviewHudColors.cyan.withValues(alpha: 0.14)
                      : AppColors.accentLight,
                  borderRadius: AppRadius.md,
                  border: isDark
                      ? Border.all(
                          color: ReviewHudColors.cyan.withValues(alpha: 0.35),
                        )
                      : null,
                ),
                child: Icon(
                  Icons.two_wheeler_rounded,
                  color: isDark ? ReviewHudColors.cyan : AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.fullName ?? AdminStrings.missing,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: isDark ? ReviewHudColors.text : null,
                      ),
                    ),
                    Text(
                      driver.email ?? '',
                      style: AppTextStyles.bodySmall.copyWith(color: muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.licensePlate ?? AdminStrings.missing,
                      style: AppTextStyles.mono.copyWith(
                        color: isDark ? ReviewHudColors.cyan : null,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      driver.vehicleBrandModel ??
                          driver.vehicleType ??
                          AdminStrings.missing,
                      style: AppTextStyles.bodySmall.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tone.withValues(alpha: isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: tone.withValues(alpha: isDark ? 0.5 : 0.3),
                      ),
                    ),
                    child: Text(
                      AdminStrings.approvalLabel(driver.approvalStatus),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: tone,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: isDark ? ReviewHudColors.amber : AppColors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      driver.ratingCount > 0
                          ? driver.rating?.toStringAsFixed(1) ?? '—'
                          : '—',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReviewHudColors.text : null,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Text(
                  AdminStrings.completedCount(driver.totalDeliveries),
                  style: AppTextStyles.bodySmall.copyWith(color: muted),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark
                    ? ReviewHudColors.textMuted
                    : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
