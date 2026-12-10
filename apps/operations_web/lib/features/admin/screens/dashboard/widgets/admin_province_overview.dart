import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../../../widgets/twin/hud/admin_hud_center_chart.dart';
import '../../../widgets/twin/hud/admin_hud_left_panels.dart';
import '../../../widgets/twin/map/vietnam_3d_map_panel.dart';
import 'province_cockpit_left_panels.dart';
import 'province_cockpit_right_panels.dart';

/// Buồng lái Tổng quan Cấp Tỉnh Đa Biểu đồ (v2):
/// - Đỉnh: Dải 6 chỉ số tổng quan tỉnh (ProvinceExecutiveKpiStrip)
/// - Trái: Phễu trạng thái 5 nhóm · Sóng kép 24h · Top 5 nhóm hàng hóa
/// - Giữa: Bản đồ 3D Địa giới Độc lập (ẩn 33 tỉnh khác) · Cột + Đường xu hướng khung giờ
/// - Phải: Vòng Donut cơ cấu 3 tab · Radar chất lượng 5 trục & cụm nóng · Đồng hồ SLA & cảnh báo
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
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        ProvinceLifecycleFunnelPanel(stats: stats, onNavigate: onNavigate),
        AdminDualWaveChartPanel(snapshot: snapshot, selectedProvince: stats),
        ProvinceCargoBreakdownPanel(stats: stats, onNavigate: onNavigate),
      ],
    );

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        ProvinceStructureDonutPanel(stats: stats),
        ProvinceQualityRadarPanel(snapshot: snapshot, stats: stats),
        ProvinceGaugesAndAlertsPanel(
          snapshot: snapshot,
          stats: stats,
          onNavigate: onNavigate,
        ),
      ],
    );

    return TweenAnimationBuilder<double>(
      key: ValueKey('province-cockpit-${stats.geo.code}'),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1.0 - t) * 10.0),
          child: child,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;

          Widget buildMap(double height) => Vietnam3DMapPanel(
            snapshot: snapshot,
            statsByCode: provinces,
            selectedProvinceCode: stats.geo.code,
            onSelectProvince: onSelectProvince,
            onNavigate: onNavigate,
            isolateProvince: true,
            height: height,
          );

          final comboChart = AdminComboBarLinePanel(
            snapshot: snapshot,
            selectedProvince: stats,
          );

          Widget cockpitBody;
          if (w >= 1060 && !largeText) {
            final mapHeight = (w * 0.34).clamp(430.0, 530.0);
            cockpitBody = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(flex: 27, child: leftColumn),
                Expanded(
                  flex: 45,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [buildMap(mapHeight), comboChart],
                  ),
                ),
                Expanded(flex: 28, child: rightColumn),
              ],
            );
          } else if (w >= 720 && !largeText) {
            cockpitBody = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                buildMap(440),
                comboChart,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Expanded(child: leftColumn),
                    Expanded(child: rightColumn),
                  ],
                ),
              ],
            );
          } else {
            cockpitBody = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                buildMap(360),
                comboChart,
                leftColumn,
                rightColumn,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              ProvinceExecutiveKpiStrip(
                snapshot: snapshot,
                stats: stats,
                onNavigate: onNavigate,
              ),
              cockpitBody,
              Text(
                AdminTwinStrings.provinceDataScope,
                style: AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.textSecondary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
