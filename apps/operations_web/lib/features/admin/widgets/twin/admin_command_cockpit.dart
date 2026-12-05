import 'package:flutter/material.dart';

import '../../models/admin_section.dart';
import '../../models/admin_snapshot.dart';
import '../../models/admin_twin_snapshot.dart';
import '../../models/vietnam_province_models.dart';
import 'hud/admin_hud_center_chart.dart';
import 'hud/admin_hud_left_panels.dart';
import 'hud/admin_hud_right_panels.dart';
import 'map/vietnam_3d_map_panel.dart';

/// Bố cục Big-Screen Command Center 3 cột giống ảnh mẫu:
/// - Trái: Giám sát 2×2 · Biểu đồ sóng kép · Biểu đồ cột nhóm 3 màu
/// - Giữa: Bản đồ 3D Việt Nam 34 tỉnh tương tác · Biểu đồ kết hợp Cột phát sáng + Đường xu hướng
/// - Phải: 2 Quả cầu quy mô · Radar 5 trục + Dòng sự kiện · Đồng hồ vòng cung hiệu suất
class AdminCommandCockpit extends StatelessWidget {
  const AdminCommandCockpit({
    required this.snapshot,
    required this.admin,
    required this.statsByCode,
    required this.selectedProvinceCode,
    required this.onSelectProvince,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final AdminSnapshot? admin;
  final Map<String, VietnamProvinceStats> statsByCode;
  final String? selectedProvinceCode;
  final ValueChanged<String?> onSelectProvince;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final selectedProvince = selectedProvinceCode == null
        ? null
        : statsByCode[selectedProvinceCode];
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminMonitorMatrixPanel(
          snapshot: snapshot,
          selectedProvince: selectedProvince,
          onNavigate: onNavigate,
        ),
        const SizedBox(height: 12),
        AdminDualWaveChartPanel(
          snapshot: snapshot,
          selectedProvince: selectedProvince,
        ),
        const SizedBox(height: 12),
        AdminGroupedBarPanel(
          snapshot: snapshot,
          selectedProvince: selectedProvince,
          onNavigate: onNavigate,
        ),
      ],
    );

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminOrbStatsPanel(
          snapshot: snapshot,
          admin: admin,
          selectedProvince: selectedProvince,
          onNavigate: onNavigate,
        ),
        const SizedBox(height: 12),
        AdminRadarAndFeedPanel(
          snapshot: snapshot,
          selectedProvince: selectedProvince,
          onNavigate: onNavigate,
        ),
        const SizedBox(height: 12),
        AdminRadialGaugesPanel(
          snapshot: snapshot,
          selectedProvince: selectedProvince,
          onNavigate: onNavigate,
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;

        // Màn desktop lớn: hiển thị trọn bộ 3 cột Big-Screen Command Center như ảnh mẫu!
        if (w >= 1060 && !largeText) {
          final mapHeight = (w * 0.34).clamp(440.0, 540.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 28, child: leftColumn),
              const SizedBox(width: 12),
              Expanded(
                flex: 44,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Vietnam3DMapPanel(
                      snapshot: snapshot,
                      statsByCode: statsByCode,
                      selectedProvinceCode: selectedProvinceCode,
                      onSelectProvince: onSelectProvince,
                      onNavigate: onNavigate,
                      height: mapHeight,
                    ),
                    const SizedBox(height: 12),
                    AdminComboBarLinePanel(
                      snapshot: snapshot,
                      selectedProvince: selectedProvince,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(flex: 28, child: rightColumn),
            ],
          );
        }

        // Màn tablet / laptop vừa: bản đồ 3D nổi bật toàn chiều ngang + 2 cột thống kê bên dưới
        if (w >= 720 && !largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Vietnam3DMapPanel(
                snapshot: snapshot,
                statsByCode: statsByCode,
                selectedProvinceCode: selectedProvinceCode,
                onSelectProvince: onSelectProvince,
                onNavigate: onNavigate,
                height: 450,
              ),
              const SizedBox(height: 12),
              AdminComboBarLinePanel(
                snapshot: snapshot,
                selectedProvince: selectedProvince,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: leftColumn),
                  const SizedBox(width: 12),
                  Expanded(child: rightColumn),
                ],
              ),
            ],
          );
        }

        // Màn hẹp / mobile / cỡ chữ lớn: xếp dọc an toàn không tràn
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Vietnam3DMapPanel(
              snapshot: snapshot,
              statsByCode: statsByCode,
              selectedProvinceCode: selectedProvinceCode,
              onSelectProvince: onSelectProvince,
              onNavigate: onNavigate,
              height: 360,
            ),
            const SizedBox(height: 12),
            AdminComboBarLinePanel(
              snapshot: snapshot,
              selectedProvince: selectedProvince,
            ),
            const SizedBox(height: 12),
            leftColumn,
            const SizedBox(height: 12),
            rightColumn,
          ],
        );
      },
    );
  }
}
