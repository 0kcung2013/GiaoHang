import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/admin_snapshot.dart';
import '../utils/admin_formatters.dart';
import 'admin_surface.dart';

class AdminMetrics extends StatelessWidget {
  const AdminMetrics({
    super.key,
    required this.snapshot,
    required this.loading,
  });
  final AdminSnapshot? snapshot;
  final bool loading;
  static const _items = [
    (AdminMetric.orders, Icons.inventory_2_rounded, ReviewHudColors.cyan),
    (AdminMetric.active, Icons.local_shipping_rounded, ReviewHudColors.blue),
    (AdminMetric.waiting, Icons.hourglass_top_rounded, ReviewHudColors.amber),
    (AdminMetric.delivered, Icons.task_alt_rounded, ReviewHudColors.emerald),
    (AdminMetric.drivers, Icons.two_wheeler_rounded, ReviewHudColors.violet),
    (AdminMetric.customers, Icons.people_alt_rounded, ReviewHudColors.cyan),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final columns = constraints.maxWidth >= 1100 && scale < 1.3
            ? 6
            : constraints.maxWidth >= 700 && scale < 1.5
            ? 3
            : constraints.maxWidth >= 420
            ? 2
            : 1;
        final width =
            (constraints.maxWidth - AppSpacing.md * (columns - 1)) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final (metric, icon, hudColor) in _items)
              SizedBox(
                width: width,
                child: isDark
                    ? Container(
                        decoration: BoxDecoration(
                          color: const Color(0xEB071428),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ReviewHudColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 2,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    hudColor.withValues(alpha: 0.85),
                                    hudColor.withValues(alpha: 0.1),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: _tileBody(
                                metric,
                                icon,
                                hudColor: hudColor,
                                isDark: true,
                                scale: scale,
                              ),
                            ),
                          ],
                        ),
                      )
                    : AdminSurface(
                        child: _tileBody(
                          metric,
                          icon,
                          hudColor: hudColor,
                          isDark: false,
                          scale: scale,
                        ),
                      ),
              ),
          ],
        );
      },
    );
  }

  Widget _tileBody(
    AdminMetric metric,
    IconData icon, {
    required Color hudColor,
    required bool isDark,
    required double scale,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: 40 * scale),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isDark ? hudColor : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                metric.label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      if (loading && snapshot == null)
        Container(
          height: 30,
          width: 72,
          decoration: BoxDecoration(
            color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
            borderRadius: AppRadius.sm,
          ),
        )
      else
        Text(
          formatAdminCount(snapshot?[metric]),
          style: isDark
              ? AppTextStyles.mono.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: hudColor,
                )
              : AppTextStyles.displayMedium,
        ),
    ],
  );
}
