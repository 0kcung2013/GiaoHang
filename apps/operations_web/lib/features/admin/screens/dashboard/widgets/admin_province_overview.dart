import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../../../utils/admin_formatters.dart';
import '../../../widgets/twin/admin_twin_panel.dart';
import '../../../widgets/twin/hud/admin_hud_left_panels.dart';
import '../../../widgets/twin/map/vietnam_3d_map_panel.dart';

class AdminProvinceOverview extends StatelessWidget {
  const AdminProvinceOverview({
    super.key,
    required this.snapshot,
    required this.stats,
    required this.provinces,
    required this.onSelectProvince,
    required this.onNavigate,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats stats;
  final Map<String, VietnamProvinceStats> provinces;
  final ValueChanged<String?> onSelectProvince;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          constraints.maxWidth >= 860 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.3;
      final map = Vietnam3DMapPanel(
        snapshot: snapshot,
        statsByCode: provinces,
        selectedProvinceCode: stats.geo.code,
        onSelectProvince: onSelectProvince,
        onNavigate: onNavigate,
        isolateProvince: true,
        height: wide ? 465 : 360,
      );
      final figures = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          _ProvinceOrderBreakdown(stats: stats),
          AdminDualWaveChartPanel(snapshot: snapshot, selectedProvince: stats),
          Text(
            AdminTwinStrings.provinceDataScope,
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textSecondary,
            ),
          ),
        ],
      );
      if (!wide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [map, figures],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Expanded(flex: 7, child: map),
          Expanded(flex: 4, child: figures),
        ],
      );
    },
  );
}

class _ProvinceOrderBreakdown extends StatelessWidget {
  const _ProvinceOrderBreakdown({required this.stats});

  final VietnamProvinceStats stats;

  @override
  Widget build(BuildContext context) {
    final states = [
      ('waiting_pickup', stats.waitingOrders, ReviewHudColors.amber),
      ('in_progress', stats.inProgressOrders, ReviewHudColors.cyan),
      ('delivered', stats.deliveredOrders, ReviewHudColors.emerald),
      ('cancelled_returned', stats.cancelledOrders, ReviewHudColors.violet),
    ];
    return AdminTwinPanel(
      title: AdminTwinStrings.statusTitle,
      icon: Icons.bar_chart_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 9,
        children: [
          for (final (key, count, color) in states)
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    AdminTwinStrings.statusLabels[key]!,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: ExcludeSemantics(
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: stats.orderCount == 0
                          ? 0
                          : count / stats.orderCount,
                      borderRadius: AppRadius.full,
                      color: color,
                      backgroundColor: ReviewHudColors.border,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    formatAdminCount(count),
                    textAlign: TextAlign.end,
                    style: AppTextStyles.mono.copyWith(
                      color: ReviewHudColors.text,
                    ),
                  ),
                ),
              ],
            ),
          Text(
            '${AdminTwinStrings.mapOrdersLate} · ${formatAdminCount(stats.lateOrders)}',
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.amber,
            ),
          ),
        ],
      ),
    );
  }
}
