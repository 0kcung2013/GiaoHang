import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';

/// Thẻ HUD kính mờ hiển thị đầy đủ thông tin của tỉnh đang được chọn trên bản đồ 3D.
class VietnamProvinceTelemetryCard extends StatelessWidget {
  const VietnamProvinceTelemetryCard({
    required this.stats,
    required this.selectedPoint,
    required this.activeProvinces,
    required this.onClose,
    required this.onSelectProvince,
    required this.onSelectPoint,
    required this.onNavigate,
    super.key,
  });

  final VietnamProvinceStats stats;
  final AdminTwinPoint? selectedPoint;
  final List<VietnamProvinceStats> activeProvinces;
  final VoidCallback onClose;
  final ValueChanged<String> onSelectProvince;
  final ValueChanged<AdminTwinPoint?> onSelectPoint;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final geo = stats.geo;
    final onTime = stats.onTimeRatePct;
    final recentItems = stats.points.take(4).toList(growable: false);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF2071D3B), Color(0xEC041024)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ReviewHudColors.borderStrong, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Thanh tiêu đề phát sáng cyan
          Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x3300E5FF), Color(0x0D00E5FF)],
              ),
              border: Border(
                bottom: BorderSide(color: ReviewHudColors.border),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: stats.hasAlert
                        ? ReviewHudColors.red
                        : ReviewHudColors.cyan,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        geo.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Mã ${geo.code} · ${geo.region}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 9.5,
                          color: ReviewHudColors.cyan.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('vietnam-map-back-national'),
                  onPressed: onClose,
                  style: TextButton.styleFrom(
                    foregroundColor: ReviewHudColors.cyan,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.public_rounded, size: 13),
                  label: const Text('Toàn quốc', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 4 ô chỉ số trực tiếp của tỉnh
                Row(
                  children: [
                    Expanded(
                      child: _ProvinceMiniStat(
                        label: 'Đơn hàng',
                        value: '${stats.orderCount}',
                        sub: stats.inProgressOrders > 0
                            ? '${stats.inProgressOrders} đang giao'
                            : 'trong mốc',
                        color: ReviewHudColors.cyan,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _ProvinceMiniStat(
                        label: 'Tài xế',
                        value: '${stats.driverCount}',
                        sub: '${stats.readyDrivers} sẵn sàng',
                        color: ReviewHudColors.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _ProvinceMiniStat(
                        label: 'Trễ hạn',
                        value: '${stats.lateOrders}',
                        sub: stats.waitingOrders > 0
                            ? '${stats.waitingOrders} chờ nhận'
                            : 'đơn quá hạn',
                        color: stats.lateOrders > 0
                            ? ReviewHudColors.red
                            : ReviewHudColors.amber,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _ProvinceMiniStat(
                        label: 'CSKH',
                        value: '${stats.ticketCount}',
                        sub: stats.overdueTickets > 0
                            ? '${stats.overdueTickets} quá SLA'
                            : 'hồ sơ mở',
                        color: stats.overdueTickets > 0
                            ? ReviewHudColors.red
                            : ReviewHudColors.violet,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),
                // Thanh tỷ lệ đúng hạn của tỉnh
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tỷ lệ đúng hạn',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 10.5,
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      onTime == null ? '—' : '${onTime.toStringAsFixed(1)}%',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.emerald,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Container(
                    height: 5,
                    color: const Color(0xFF0A223D),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: onTime == null
                          ? 0.0
                          : (onTime / 100.0).clamp(0.04, 1.0),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              ReviewHudColors.cyan,
                              ReviewHudColors.emerald,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Điểm GPS đang chọn cụ thể bên trong tỉnh
                if (selectedPoint != null) ...[
                  const SizedBox(height: 9),
                  _SelectedPointChip(
                    point: selectedPoint!,
                    onClear: () => onSelectPoint(null),
                    onOpen: () => onNavigate(_sectionFor(selectedPoint!.kind)),
                  ),
                ],

                // Danh sách điểm gần đây trong tỉnh (hoặc gợi ý tỉnh đang có hoạt động)
                const SizedBox(height: 9),
                if (recentItems.isNotEmpty) ...[
                  Text(
                    'HOẠT ĐỘNG TẠI ${geo.name.toUpperCase()}',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 9.5,
                      letterSpacing: 0.7,
                      color: ReviewHudColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final pt in recentItems)
                    _ProvincePointRow(
                      point: pt,
                      selected: pt == selectedPoint,
                      onTap: () => onSelectPoint(pt == selectedPoint ? null : pt),
                    ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0x88040E21),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: ReviewHudColors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chưa phát sinh vận đơn tại ${geo.name} trong mốc đang xem.',
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 10.5,
                            color: ReviewHudColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Tọa độ tâm: ${geo.centerLat.toStringAsFixed(2)}°N, ${geo.centerLng.toStringAsFixed(2)}°E',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 9.5,
                            color: ReviewHudColors.textMuted,
                          ),
                        ),
                        if (activeProvinces.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              for (final p in activeProvinces.take(3))
                                InkWell(
                                  onTap: () => onSelectProvince(p.geo.code),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ReviewHudColors.cyan.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: ReviewHudColors.cyan.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      '${p.geo.name} (${p.totalActivity})',
                                      style: AppTextStyles.mono.copyWith(
                                        fontSize: 9.5,
                                        color: ReviewHudColors.cyan,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _ActionLinkButton(
                        label: 'Đơn hàng',
                        icon: Icons.inventory_2_outlined,
                        onTap: () => onNavigate(AdminSection.orders),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _ActionLinkButton(
                        label: 'Hành trình',
                        icon: Icons.route_rounded,
                        onTap: () => onNavigate(AdminSection.journeys),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  AdminSection _sectionFor(AdminTwinPointKind kind) => switch (kind) {
    AdminTwinPointKind.order => AdminSection.orders,
    AdminTwinPointKind.driver => AdminSection.journeys,
    AdminTwinPointKind.ticket => AdminSection.monitoring,
  };
}

class _ProvinceMiniStat extends StatelessWidget {
  const _ProvinceMiniStat({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  final String label, value, sub;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0x99040E21),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 10,
            color: ReviewHudColors.textMuted,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          style: AppTextStyles.mono.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
            height: 1.15,
          ),
        ),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 9.5,
            color: ReviewHudColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

class _ProvincePointRow extends StatelessWidget {
  const _ProvincePointRow({
    required this.point,
    required this.selected,
    required this.onTap,
  });

  final AdminTwinPoint point;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (point.kind) {
      AdminTwinPointKind.order =>
        point.flag ? ReviewHudColors.red : ReviewHudColors.cyan,
      AdminTwinPointKind.driver =>
        point.flag ? ReviewHudColors.amber : ReviewHudColors.emerald,
      AdminTwinPointKind.ticket =>
        point.flag ? ReviewHudColors.red : ReviewHudColors.violet,
    };
    final kindLabel = switch (point.kind) {
      AdminTwinPointKind.order => 'Đơn',
      AdminTwinPointKind.driver => 'Tài xế',
      AdminTwinPointKind.ticket => 'CSKH',
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                point.code ?? kindLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              point.status != null
                  ? AdminTwinStrings.statusLabel(point.status!)
                  : kindLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 9.5,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedPointChip extends StatelessWidget {
  const _SelectedPointChip({
    required this.point,
    required this.onClear,
    required this.onOpen,
  });

  final AdminTwinPoint point;
  final VoidCallback onClear;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xCC061C38),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: ReviewHudColors.cyan.withValues(alpha: 0.6)),
    ),
    child: Row(
      children: [
        const Icon(Icons.my_location_rounded, size: 13, color: ReviewHudColors.cyan),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '${point.code ?? 'Điểm chọn'}${point.status != null ? ' · ${AdminTwinStrings.statusLabel(point.status!)}' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.mono.copyWith(
              fontSize: 10,
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              AdminTwinStrings.open,
              style: AppTextStyles.mono.copyWith(
                fontSize: 10,
                color: ReviewHudColors.cyan,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        InkWell(
          onTap: onClear,
          child: const Icon(Icons.close_rounded, size: 14, color: ReviewHudColors.textMuted),
        ),
      ],
    ),
  );
}

class _ActionLinkButton extends StatelessWidget {
  const _ActionLinkButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xCC092040),
    borderRadius: BorderRadius.circular(5),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: ReviewHudColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 13, color: ReviewHudColors.cyan),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 10.5,
                  color: ReviewHudColors.text,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
