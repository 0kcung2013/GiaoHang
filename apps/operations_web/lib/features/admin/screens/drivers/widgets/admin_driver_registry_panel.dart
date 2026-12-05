import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../../core/widgets/stored_media_image.dart';
import '../../../../support_reviews/twin/review_hud_theme.dart';
import 'admin_driver_table.dart';

class AdminDriverRegistryPanel extends StatelessWidget {
  const AdminDriverRegistryPanel({
    super.key,
    required this.drivers,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpenDriver,
  });

  final List<DriverModel> drivers;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<DriverModel> onOpenDriver;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (loading) {
      return Center(
        child: CircularProgressIndicator(
          color: isDark ? ReviewHudColors.cyan : AppColors.accent,
        ),
      );
    }
    if (error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                color: isDark ? ReviewHudColors.amber : AppColors.warning,
                size: 36,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: isDark
                      ? ReviewHudColors.cyan
                      : AppColors.primary,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    if (drivers.isEmpty) {
      return Center(
        child: Text(
          'Không có tài xế nào',
          style: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 850 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
          return AdminDriverTable(drivers: drivers, onOpen: onOpenDriver);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          itemCount: drivers.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final driver = drivers[index];
            return _DriverRegistryCard(
              driver: driver,
              onTap: () => onOpenDriver(driver),
            );
          },
        );
      },
    );
  }
}

class _DriverRegistryCard extends StatelessWidget {
  const _DriverRegistryCard({required this.driver, required this.onTap});

  final DriverModel driver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = _DriverStatusVisual.from(driver.approvalStatus);
    final vehicleLine = [
      driver.vehicleType,
      driver.vehicleBrandModel,
      driver.vehicleColor,
    ].where((value) => value?.trim().isNotEmpty == true).join(' · ');

    return Material(
      color: isDark ? const Color(0xEB071428) : AppColors.bgCard,
      borderRadius: AppRadius.lg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lg,
        hoverColor: isDark
            ? ReviewHudColors.cyan.withValues(alpha: 0.08)
            : null,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lg,
            border: Border.all(
              color: isDark ? ReviewHudColors.border : AppColors.border,
            ),
            boxShadow: isDark ? null : AppShadow.subtle,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? ReviewHudColors.cyan.withValues(alpha: 0.14)
                          : AppColors.primary.withValues(alpha: 0.08),
                    ),
                    child: StoredMediaImage(
                      storedValue: driver.avatarUrl,
                      fallback: Icon(
                        Icons.person_rounded,
                        color: isDark
                            ? ReviewHudColors.cyan
                            : AppColors.primary,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          driver.fullName ?? 'Chưa có tên',
                          style: AppTextStyles.headingSmall.copyWith(
                            color: isDark
                                ? ReviewHudColors.text
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          driver.email ?? '',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? ReviewHudColors.textSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: status.color.withValues(
                        alpha: isDark ? 0.16 : 0.1,
                      ),
                      borderRadius: AppRadius.full,
                      border: Border.all(
                        color: status.color.withValues(
                          alpha: isDark ? 0.5 : 0.3,
                        ),
                      ),
                    ),
                    child: Text(
                      status.label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: status.color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: driver.phone ?? 'Chưa có SĐT',
              ),
              const SizedBox(height: AppSpacing.xs),
              _InfoRow(
                icon: Icons.directions_car_outlined,
                label: vehicleLine.isEmpty ? 'Chưa có xe' : vehicleLine,
              ),
              if (driver.licensePlate?.trim().isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.xs),
                _InfoRow(
                  icon: Icons.pin_outlined,
                  label: driver.licensePlate!.trim(),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Chạm để xem giấy tờ KYC và duyệt',
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark ? ReviewHudColors.cyan : AppColors.info,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? ReviewHudColors.textSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DriverStatusVisual {
  const _DriverStatusVisual(this.label, this.color);

  final String label;
  final Color color;

  factory _DriverStatusVisual.from(String status) => switch (status) {
    'pending' => const _DriverStatusVisual('Chờ duyệt', AppColors.warning),
    'approved' => const _DriverStatusVisual('Đã duyệt', AppColors.success),
    'rejected' => const _DriverStatusVisual('Từ chối', AppColors.error),
    _ => _DriverStatusVisual(status, AppColors.textMuted),
  };
}
