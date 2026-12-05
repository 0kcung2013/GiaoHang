import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../../support_reviews/twin/review_hud_theme.dart';

class AdminDriverProfileChangeCard extends StatelessWidget {
  const AdminDriverProfileChangeCard({
    super.key,
    required this.request,
    required this.onTap,
  });

  final DriverProfileChangeRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final snapshot = request.currentSnapshot ?? const <String, Object?>{};
    final name = snapshot['full_name']?.toString().trim();
    final changeCount = buildDriverProfileDiff(request).length;
    final isApplying = request.status == DriverProfileChangeStatus.applying;
    final badgeColor = isApplying
        ? (isDark ? ReviewHudColors.cyan : AppColors.info)
        : (isDark ? ReviewHudColors.amber : AppColors.warning);

    return Material(
      color: isDark ? const Color(0xEB071428) : AppColors.bgCard,
      borderRadius: AppRadius.lg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lg,
        hoverColor: isDark ? ReviewHudColors.cyan.withValues(alpha: 0.08) : null,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lg,
            border: Border.all(
              color: isDark ? ReviewHudColors.border : AppColors.border,
            ),
            boxShadow: isDark ? null : AppShadow.subtle,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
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
                  Icons.manage_accounts_outlined,
                  color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name?.isNotEmpty == true
                          ? name!
                          : 'Tài xế ${request.driverId}',
                      style: AppTextStyles.headingSmall.copyWith(
                        color: isDark
                            ? ReviewHudColors.text
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '$changeCount thay đổi',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      request.reason?.trim().isNotEmpty == true
                          ? request.reason!.trim()
                          : 'Không có lý do',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? ReviewHudColors.textSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: isDark ? 0.16 : 0.1),
                  borderRadius: AppRadius.full,
                  border: isDark
                      ? Border.all(color: badgeColor.withValues(alpha: 0.5))
                      : null,
                ),
                child: Text(
                  isApplying ? 'Đang áp dụng' : 'Chờ duyệt',
                  style: AppTextStyles.labelSmall.copyWith(color: badgeColor),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.chevron_right_rounded,
                color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
