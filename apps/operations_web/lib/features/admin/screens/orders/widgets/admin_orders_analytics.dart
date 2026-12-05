import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_orders/models/support_order.dart';
import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../widgets/lookup_charts/admin_lookup_viz_kit.dart';

/// Khối KPI và 2 biểu đồ trực quan (Cột+Đường khung giờ & Donut tỷ trọng trạng thái)
/// cho trang Tra cứu Đơn hàng Admin.
class AdminOrdersAnalytics extends StatelessWidget {
  const AdminOrdersAnalytics({
    required this.orders,
    required this.activeStatus,
    required this.loading,
    required this.onSelectStatus,
    super.key,
  });

  final List<SupportOrder> orders;
  final String? activeStatus;
  final bool loading;
  final ValueChanged<String?> onSelectStatus;

  static const _activeStatuses = {
    'pending',
    'confirmed',
    'assigned',
    'picking_up',
    'delivering',
  };
  static const _issueStatuses = {
    'cancelled',
    'risk_hold',
    'return_approved',
    'returning',
    'returned',
  };

  @override
  Widget build(BuildContext context) {
    final total = orders.length;
    final emptyLoading = loading && total == 0;
    final delivering = orders
        .where((o) => _activeStatuses.contains(o.status))
        .length;
    final delivered = orders.where((o) => o.status == 'delivered').length;
    final issue = orders.where((o) => _issueStatuses.contains(o.status)).length;
    final pendingPickup = orders
        .where(
          (o) =>
              o.status == 'pending' ||
              o.status == 'confirmed' ||
              o.status == 'assigned' ||
              o.status == 'picking_up',
        )
        .length;
    final inTransit = orders.where((o) => o.status == 'delivering').length;

    final deliveredRate = total > 0 ? ((delivered / total) * 100).round() : 0;

    // 6 khung giờ trong ngày (mỗi khung 4 giờ) tính trên danh sách đơn đã tải.
    const bucketLabels = ['00–04', '04–08', '08–12', '12–16', '16–20', '20–24'];
    final totalBuckets = List<double>.filled(6, 0);
    final deliveredBuckets = List<double>.filled(6, 0);
    for (final order in orders) {
      final hour = order.createdAt.toLocal().hour;
      final idx = (hour ~/ 4).clamp(0, 5);
      totalBuckets[idx] += 1;
      if (order.status == 'delivered') {
        deliveredBuckets[idx] += 1;
      }
    }

    final kpiStrip = LookupKpiStrip(
      items: [
        LookupKpiItem(
          key: const Key('admin-orders-kpi-total'),
          label: 'ĐƠN HIỂN THỊ',
          value: emptyLoading ? '—' : '$total',
          icon: Icons.inventory_2_outlined,
          accent: ReviewHudColors.cyan,
          selected: activeStatus == null,
          onTap: () => onSelectStatus(null),
        ),
        LookupKpiItem(
          key: const Key('admin-orders-kpi-active'),
          label: 'ĐANG VẬN CHUYỂN',
          value: emptyLoading ? '—' : '$delivering',
          icon: Icons.local_shipping_outlined,
          accent: ReviewHudColors.amber,
          selected: activeStatus == 'delivering',
          onTap: () =>
              onSelectStatus(activeStatus == 'delivering' ? null : 'delivering'),
        ),
        LookupKpiItem(
          key: const Key('admin-orders-kpi-delivered'),
          label: 'ĐÃ GIAO',
          value: emptyLoading ? '—' : '$delivered',
          badge: total > 0 ? '$deliveredRate%' : null,
          icon: Icons.check_circle_outline_rounded,
          accent: ReviewHudColors.emerald,
          selected: activeStatus == 'delivered',
          onTap: () =>
              onSelectStatus(activeStatus == 'delivered' ? null : 'delivered'),
        ),
        LookupKpiItem(
          key: const Key('admin-orders-kpi-issue'),
          label: 'HỦY / HOÀN / GIỮ',
          value: emptyLoading ? '—' : '$issue',
          icon: Icons.warning_amber_rounded,
          accent: ReviewHudColors.red,
          selected: activeStatus == 'cancelled',
          onTap: () =>
              onSelectStatus(activeStatus == 'cancelled' ? null : 'cancelled'),
        ),
      ],
    );

    final comboCard = LookupChartCard(
      title: 'Phân bổ đơn theo khung giờ',
      padding: const EdgeInsets.all(11),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LegendDot(color: ReviewHudColors.cyan, label: 'Tổng'),
          const SizedBox(width: 10),
          _LegendDot(color: ReviewHudColors.emerald, label: 'Đã giao'),
        ],
      ),
      child: LookupComboBarLineChart(
        labels: bucketLabels,
        barValues: totalBuckets,
        lineValues: deliveredBuckets,
        height: 102,
      ),
    );

    final donutCard = LookupChartCard(
      title: 'Tỷ trọng trạng thái',
      padding: const EdgeInsets.all(11),
      child: LookupDonutChart(
        size: 104,
        centerValue: total > 0 ? '$deliveredRate%' : '—',
        centerLabel: 'ĐẠT',
        segments: [
          LookupDonutSegment(
            label: 'Đã giao',
            count: delivered,
            color: ReviewHudColors.emerald,
            onTap: () => onSelectStatus(
              activeStatus == 'delivered' ? null : 'delivered',
            ),
          ),
          LookupDonutSegment(
            label: 'Đang giao',
            count: inTransit,
            color: ReviewHudColors.cyan,
            onTap: () => onSelectStatus(
              activeStatus == 'delivering' ? null : 'delivering',
            ),
          ),
          LookupDonutSegment(
            label: 'Chờ / Lấy',
            count: pendingPickup,
            color: ReviewHudColors.amber,
            onTap: () =>
                onSelectStatus(activeStatus == 'pending' ? null : 'pending'),
          ),
          LookupDonutSegment(
            label: 'Hủy / Hoàn',
            count: issue,
            color: ReviewHudColors.red,
            onTap: () => onSelectStatus(
              activeStatus == 'cancelled' ? null : 'cancelled',
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kpiStrip,
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 680) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: comboCard),
                  const SizedBox(width: 10),
                  Expanded(flex: 5, child: donutCard),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [comboCard, const SizedBox(height: 10), donutCard],
            );
          },
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: AppTextStyles.mono.copyWith(
          fontSize: 9.5,
          color: ReviewHudColors.textMuted,
        ),
      ),
    ],
  );
}
