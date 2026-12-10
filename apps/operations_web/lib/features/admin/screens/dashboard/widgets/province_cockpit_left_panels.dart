import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../../../utils/admin_formatters.dart';
import '../../../widgets/twin/admin_twin_panel.dart';
import '../../../widgets/twin/hud/admin_scifi_frame.dart';

/// Dải 6 chỉ số tổng quan cấp tỉnh ở đỉnh buồng lái (tự động thích ứng 1–6 cột).
class ProvinceExecutiveKpiStrip extends StatelessWidget {
  const ProvinceExecutiveKpiStrip({
    super.key,
    required this.snapshot,
    required this.stats,
    required this.onNavigate,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats stats;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final totalSnapOrders = math.max(
      1,
      snapshot.pointsOf(AdminTwinPointKind.order).length,
    );
    final sharePct = stats.orderCount > 0
        ? '${((stats.orderCount * 100.0) / totalSnapOrders).toStringAsFixed(1)}% bản chụp'
        : 'Chưa phát sinh đơn';
    final successPct = stats.successRatePct;
    final onTimePct = stats.onTimeRatePct;
    final fleetPct = stats.fleetReadyRatePct;

    final tiles = <({
      String label,
      String value,
      String sub,
      String badge,
      Color color,
      AdminSection section,
    })>[
      (
        label: 'Tổng vận đơn tỉnh',
        value: formatAdminCount(stats.orderCount),
        sub: sharePct,
        badge: 'Mã ${stats.geo.code}',
        color: ReviewHudColors.cyan,
        section: AdminSection.orders,
      ),
      (
        label: 'Tài xế phát GPS',
        value: formatAdminCount(stats.driverCount),
        sub:
            '${formatAdminCount(stats.readyDrivers)} rảnh · ${formatAdminCount(stats.busyDrivers)} bận',
        badge: fleetPct == null ? '—' : '${fleetPct.toStringAsFixed(0)}% rảnh',
        color: ReviewHudColors.emerald,
        section: AdminSection.drivers,
      ),
      (
        label: 'Tỷ lệ giao thành công',
        value: successPct == null ? '—' : '${successPct.toStringAsFixed(1)}%',
        sub: '${formatAdminCount(stats.deliveredOrders)} đơn hoàn tất',
        badge: 'Kết quả',
        color: const Color(0xFF72F7FF),
        section: AdminSection.orders,
      ),
      (
        label: 'Tỷ lệ đúng hạn SLA',
        value: onTimePct == null ? '—' : '${onTimePct.toStringAsFixed(1)}%',
        sub:
            '${formatAdminCount(math.max(0, stats.orderCount - stats.lateOrders))}/${formatAdminCount(stats.orderCount)} đúng hạn',
        badge: 'SLA',
        color: ReviewHudColors.amber,
        section: AdminSection.journeys,
      ),
      (
        label: 'Đơn trễ & Chờ nhận',
        value: formatAdminCount(stats.lateOrders),
        sub: '${formatAdminCount(stats.waitingOrders)} đơn đang chờ nhận',
        badge: stats.lateOrders > 0 ? 'Chú ý' : 'Ổn định',
        color: stats.lateOrders > 0
            ? ReviewHudColors.red
            : ReviewHudColors.emerald,
        section: AdminSection.orders,
      ),
      (
        label: 'Hồ sơ CSKH & Rủi ro',
        value: formatAdminCount(stats.ticketCount),
        sub: stats.overdueTickets > 0
            ? '${formatAdminCount(stats.overdueTickets)} hồ sơ quá SLA'
            : '0 hồ sơ quá SLA',
        badge: stats.overdueTickets > 0 ? 'Quá SLA' : 'Trong hạn',
        color: stats.overdueTickets > 0
            ? ReviewHudColors.red
            : ReviewHudColors.violet,
        section: AdminSection.monitoring,
      ),
    ];

    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = largeText
            ? (w >= 900 ? 3 : (w >= 540 ? 2 : 1))
            : (w >= 1180 ? 6 : (w >= 680 ? 3 : (w >= 420 ? 2 : 1)));
        const gap = 10.0;
        final tileWidth = (w - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final t in tiles)
              SizedBox(
                width: tileWidth,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onNavigate(t.section),
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xEB071C3A), Color(0xEC040E21)],
                        ),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: t.color.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  t.label.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: ReviewHudColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 18.5,
                                    fontWeight: FontWeight.w800,
                                    color: t.color,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  t.sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontSize: 10,
                                    color: ReviewHudColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: t.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: t.color.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              t.badge,
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: t.color,
                              ),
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
    );
  }
}

/// Biểu đồ 1 (Cột Trái): Phễu trạng thái vận đơn 5 nhóm của riêng tỉnh đang chọn.
class ProvinceLifecycleFunnelPanel extends StatelessWidget {
  const ProvinceLifecycleFunnelPanel({
    super.key,
    required this.stats,
    required this.onNavigate,
  });

  final VietnamProvinceStats stats;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final stages = <({
      IconData icon,
      String label,
      int count,
      Color color,
    })>[
      (
        icon: Icons.schedule_rounded,
        label: 'Chờ nhận',
        count: stats.waitingOrders,
        color: ReviewHudColors.amber,
      ),
      (
        icon: Icons.local_shipping_outlined,
        label: 'Đang giao',
        count: stats.inProgressOrders,
        color: ReviewHudColors.cyan,
      ),
      (
        icon: Icons.check_circle_outline_rounded,
        label: 'Hoàn tất',
        count: stats.deliveredOrders,
        color: ReviewHudColors.emerald,
      ),
      (
        icon: Icons.warning_amber_rounded,
        label: 'Trễ hạn',
        count: stats.lateOrders,
        color: ReviewHudColors.red,
      ),
      (
        icon: Icons.replay_rounded,
        label: 'Hủy/Hoàn',
        count: stats.cancelledOrders,
        color: ReviewHudColors.violet,
      ),
    ];

    return AdminSciFiPanel(
      title: AdminTwinStrings.statusTitle,
      subtitle: stats.geo.name,
      trailing: Text(
        '${formatAdminCount(stats.orderCount)} đơn',
        style: AppTextStyles.mono.copyWith(
          fontSize: 9.5,
          color: ReviewHudColors.textSecondary,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final cols = box.maxWidth >= 300 ? 5 : (box.maxWidth >= 190 ? 3 : 2);
          const gap = 6.0;
          final itemW = (box.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final s in stages)
                SizedBox(
                  width: itemW,
                  child: InkWell(
                    onTap: () => onNavigate(AdminSection.orders),
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xB8030D1E),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: s.color.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: s.color.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(s.icon, size: 13, color: s.color),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatAdminCount(s.count),
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: s.color,
                              ),
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            s.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 9.5,
                              color: ReviewHudColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Biểu đồ 3 (Cột Trái): Top 5 nhóm hàng hóa phát sinh trong địa giới tỉnh.
class ProvinceCargoBreakdownPanel extends StatelessWidget {
  const ProvinceCargoBreakdownPanel({
    super.key,
    required this.stats,
    required this.onNavigate,
  });

  final VietnamProvinceStats stats;
  final ValueChanged<AdminSection> onNavigate;

  static const _tones = <Color>[
    ReviewHudColors.cyan,
    ReviewHudColors.emerald,
    ReviewHudColors.amber,
    ReviewHudColors.violet,
    ReviewHudColors.red,
  ];

  @override
  Widget build(BuildContext context) {
    final items = stats.categories.take(5).toList(growable: false);
    final total = math.max(
      1,
      stats.categories.fold<int>(0, (acc, e) => acc + e.count),
    );

    return AdminSciFiPanel(
      title: AdminTwinStrings.cargoTitle,
      subtitle: stats.geo.name,
      trailing: InkWell(
        onTap: () => onNavigate(AdminSection.orders),
        child: Text(
          AdminTwinStrings.open,
          style: AppTextStyles.mono.copyWith(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: ReviewHudColors.cyan,
          ),
        ),
      ),
      child: items.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: AdminTwinNote(AdminTwinStrings.noData)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _CargoBarRow(
                    label: AdminTwinStrings.cargo(items[i].key),
                    count: items[i].count,
                    total: total,
                    color: _tones[i % _tones.length],
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.only(top: 8),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: ReviewHudColors.borderSubtle),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Tổng điểm GPS tỉnh: ${formatAdminCount(stats.totalActivity)}',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 9.5,
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Đội xe: ${formatAdminCount(stats.driverCount)} TX',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 9.5,
                          color: ReviewHudColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CargoBarRow extends StatelessWidget {
  const _CargoBarRow({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  final String label;
  final int count, total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = (count / total).clamp(0.04, 1.0);
    final pct = ((count * 100.0) / total).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ReviewHudColors.text,
                ),
              ),
            ),
            Text(
              '${formatAdminCount(count)} ($pct%)',
              style: AppTextStyles.mono.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 6,
            color: const Color(0xFF09203A),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withValues(alpha: 0.65), color],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
