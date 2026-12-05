import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/admin_strings.dart';
import '../models/admin_section.dart';
import '../models/admin_snapshot.dart';
import 'admin_surface.dart';

class AdminDecisionQueue extends StatelessWidget {
  const AdminDecisionQueue({
    super.key,
    required this.snapshot,
    required this.onNavigate,
    required this.onProfileChanges,
    required this.onDisabledAccounts,
  });
  final AdminSnapshot? snapshot;
  final ValueChanged<AdminSection> onNavigate;
  final VoidCallback onProfileChanges;
  final VoidCallback onDisabledAccounts;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AdminStrings.decisions,
          style: isDark
              ? AppTextStyles.labelLarge.copyWith(
                  color: ReviewHudColors.text,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                )
              : AppTextStyles.headingMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AdminStrings.decisionsHint,
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark
                ? ReviewHudColors.textSecondary
                : AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                constraints.maxWidth >= 850 &&
                    MediaQuery.textScalerOf(context).scale(1) < 1.3
                ? 3
                : constraints.maxWidth >= 500
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                columns;
            final items = [
              (
                AdminMetric.kyc,
                Icons.badge_rounded,
                isDark ? ReviewHudColors.amber : AppColors.accent,
                () => onNavigate(AdminSection.drivers),
              ),
              (
                AdminMetric.changes,
                Icons.manage_accounts_rounded,
                isDark ? ReviewHudColors.cyan : AppColors.accent,
                onProfileChanges,
              ),
              (
                AdminMetric.disabledAccounts,
                Icons.lock_rounded,
                isDark ? ReviewHudColors.red : AppColors.accent,
                onDisabledAccounts,
              ),
            ];
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final item in items)
                  SizedBox(
                    width: width,
                    child: Material(
                      color: isDark
                          ? const Color(0xCC051022)
                          : AppColors.bgLight,
                      borderRadius: AppRadius.md,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('admin-decision-${item.$1.name}'),
                        onTap: item.$4,
                        hoverColor: isDark
                            ? item.$3.withValues(alpha: 0.1)
                            : null,
                        borderRadius: AppRadius.md,
                        child: Container(
                          decoration: isDark
                              ? BoxDecoration(
                                  borderRadius: AppRadius.md,
                                  border: Border.all(
                                    color: item.$3.withValues(alpha: 0.36),
                                  ),
                                )
                              : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isDark)
                                Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        item.$3.withValues(alpha: 0.9),
                                        item.$3.withValues(alpha: 0.1),
                                      ],
                                    ),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 30,
                                          height: 30,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: item.$3.withValues(
                                              alpha: isDark ? 0.14 : 0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              7,
                                            ),
                                          ),
                                          child: Icon(
                                            item.$2,
                                            size: 18,
                                            color: item.$3,
                                          ),
                                        ),
                                        const Spacer(),
                                        Icon(
                                          Icons.arrow_outward_rounded,
                                          size: 17,
                                          color: isDark
                                              ? ReviewHudColors.textMuted
                                              : AppColors.textSecondary,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      snapshot?[item.$1]?.toString() ?? '—',
                                      style:
                                          (isDark
                                                  ? AppTextStyles.mono.copyWith(
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    )
                                                  : AppTextStyles.headingLarge)
                                              .copyWith(
                                                color: isDark
                                                    ? item.$3
                                                    : AppColors.textPrimary,
                                              ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      item.$1.label,
                                      style: AppTextStyles.labelMedium.copyWith(
                                        color: isDark
                                            ? ReviewHudColors.text
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );

    if (isDark) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: const Color(0xEB071428),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ReviewHudColors.border),
        ),
        child: header,
      );
    }
    return AdminSurface(child: header);
  }
}
