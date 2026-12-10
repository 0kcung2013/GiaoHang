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

enum _ProvinceDonutTab { status, fleet, tickets }

/// Biểu đồ 5 (Cột Phải): Vòng Donut cơ cấu đa chế độ của tỉnh đang chọn
/// (Trạng thái đơn / Đội xe GPS / Hồ sơ CSKH).
class ProvinceStructureDonutPanel extends StatefulWidget {
  const ProvinceStructureDonutPanel({super.key, required this.stats});

  final VietnamProvinceStats stats;

  @override
  State<ProvinceStructureDonutPanel> createState() =>
      _ProvinceStructureDonutPanelState();
}

class _ProvinceStructureDonutPanelState
    extends State<ProvinceStructureDonutPanel> {
  _ProvinceDonutTab _tab = _ProvinceDonutTab.status;

  static const _palette = <Color>[
    ReviewHudColors.cyan,
    ReviewHudColors.emerald,
    ReviewHudColors.amber,
    ReviewHudColors.violet,
    ReviewHudColors.red,
  ];

  @override
  Widget build(BuildContext context) {
    final s = widget.stats;
    final raw = switch (_tab) {
      _ProvinceDonutTab.status => s.statusDistribution,
      _ProvinceDonutTab.fleet => s.vehicles,
      _ProvinceDonutTab.tickets => s.ticketPriorities,
    };
    final slices = [
      for (var i = 0; i < raw.length; i++)
        if (raw[i].count > 0)
          (
            label: _labelFor(_tab, raw[i].key),
            count: raw[i].count,
            color: _palette[i % _palette.length],
          ),
    ];
    final total = slices.fold<int>(0, (acc, item) => acc + item.count);
    final centerCaption = switch (_tab) {
      _ProvinceDonutTab.status => 'TỔNG ĐƠN',
      _ProvinceDonutTab.fleet => 'TÀI XẾ',
      _ProvinceDonutTab.tickets => 'CSKH',
    };

    return AdminSciFiPanel(
      title: 'BIỂU ĐỒ CƠ CẤU',
      subtitle: s.geo.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              ReviewHudPillButton(
                label: 'Trạng thái',
                selected: _tab == _ProvinceDonutTab.status,
                onTap: () => setState(() => _tab = _ProvinceDonutTab.status),
              ),
              ReviewHudPillButton(
                label: 'Đội xe',
                selected: _tab == _ProvinceDonutTab.fleet,
                onTap: () => setState(() => _tab = _ProvinceDonutTab.fleet),
              ),
              ReviewHudPillButton(
                label: 'CSKH',
                selected: _tab == _ProvinceDonutTab.tickets,
                onTap: () => setState(() => _tab = _ProvinceDonutTab.tickets),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (slices.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(child: AdminTwinNote(AdminTwinStrings.noData)),
            )
          else if (slices.length == 1)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0x99040E21),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: slices.first.color.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      slices.first.label,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    '${formatAdminCount(slices.first.count)} (100%)',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: slices.first.color,
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                final donut = SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size.square(104),
                        painter: _DonutRingPainter(slices, total),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            centerCaption,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 8.5,
                              color: ReviewHudColors.textMuted,
                            ),
                          ),
                          Text(
                            formatAdminCount(total),
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in slices.take(4))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.5),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: item.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 10.5,
                                  color: ReviewHudColors.text,
                                ),
                              ),
                            ),
                            Text(
                              '${formatAdminCount(item.count)} (${((item.count * 100.0) / total).round()}%)',
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: item.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
                if (box.maxWidth < 240) {
                  return Column(
                    children: [donut, const SizedBox(height: 8), legend],
                  );
                }
                return Row(
                  children: [
                    donut,
                    const SizedBox(width: 12),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  static String _labelFor(_ProvinceDonutTab tab, String key) => switch (tab) {
    _ProvinceDonutTab.status => AdminTwinStrings.statusLabels[key] ?? key,
    _ProvinceDonutTab.fleet => AdminTwinStrings.vehicle(key),
    _ProvinceDonutTab.tickets => switch (key.toLowerCase()) {
      'critical' => 'Khẩn cấp',
      'high' => 'Ưu tiên cao',
      'medium' || 'normal' => 'Trung bình',
      'low' => 'Thấp',
      _ => key,
    },
  };
}

class _DonutRingPainter extends CustomPainter {
  const _DonutRingPainter(this.slices, this.total);

  final List<({String label, int count, Color color})> slices;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0) return;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: size.width / 2 - 8);
    var start = -math.pi / 2;
    for (final s in slices) {
      final sweep = (s.count / total) * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        math.max(0.04, sweep - 0.06),
        false,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11.5
          ..strokeCap = StrokeCap.round,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter old) =>
      old.total != total || old.slices.length != slices.length;
}

/// Biểu đồ 6 (Cột Phải): Radar chất lượng 5 trục + mật độ cụm nội tỉnh.
class ProvinceQualityRadarPanel extends StatelessWidget {
  const ProvinceQualityRadarPanel({
    super.key,
    required this.snapshot,
    required this.stats,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats stats;

  @override
  Widget build(BuildContext context) {
    final success = ((stats.successRatePct ?? snapshot.successRatePct ?? 0) /
            100.0)
        .clamp(0.0, 1.0);
    final onTime = ((stats.onTimeRatePct ?? 0) / 100.0).clamp(0.0, 1.0);
    final rating = snapshot.avgRating != null
        ? (snapshot.avgRating! / 5.0).clamp(0.0, 1.0)
        : 0.0;
    final fleet = ((stats.fleetReadyRatePct ?? 0) / 100.0).clamp(0.0, 1.0);
    final sla = ((stats.ticketSlaRatePct ?? 100.0) / 100.0).clamp(0.0, 1.0);

    final axes = <({String label, double value})>[
      (label: 'T.Công', value: success),
      (label: 'Đúng hạn', value: onTime),
      (label: 'Sao ★', value: rating),
      (label: 'Đội xe', value: fleet),
      (label: 'SLA', value: sla),
    ];

    final zones = stats.subZones.take(4).toList(growable: false);
    final peakZone = zones.isEmpty ? 1 : math.max(1, zones.first.count);

    return AdminSciFiPanel(
      title: 'RADAR CHẤT LƯỢNG & CỤM NÓNG',
      subtitle: stats.geo.name,
      child: LayoutBuilder(
        builder: (context, box) {
          final radar = SizedBox(
            width: 148,
            height: 142,
            child: CustomPaint(painter: _FiveAxisRadarPainter(axes)),
          );
          final subZoneColumn = zones.isEmpty
              ? const Center(child: AdminTwinNote(AdminTwinStrings.noData))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < zones.length; i++) ...[
                      if (i > 0) const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x99030D1E),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: ReviewHudColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    zones[i].key,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${formatAdminCount(zones[i].count)} điểm',
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: ReviewHudColors.cyan,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                height: 4,
                                color: const Color(0xFF09203A),
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor:
                                      (zones[i].count / peakZone).clamp(0.08, 1.0),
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
                          ],
                        ),
                      ),
                    ],
                  ],
                );
          if (box.maxWidth < 260) {
            return Column(
              children: [radar, const SizedBox(height: 8), subZoneColumn],
            );
          }
          return Row(
            children: [
              radar,
              const SizedBox(width: 10),
              Expanded(child: subZoneColumn),
            ],
          );
        },
      ),
    );
  }
}

class _FiveAxisRadarPainter extends CustomPainter {
  const _FiveAxisRadarPainter(this.axes);

  final List<({String label, double value})> axes;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 3);
    final radius = math.min(size.width, size.height) * 0.33;

    for (final lv in const [0.35, 0.68, 1.0]) {
      final p = Path();
      for (var i = 0; i < axes.length; i++) {
        final a = -math.pi / 2 + (i * math.pi * 2) / axes.length;
        final pt = Offset(
          center.dx + math.cos(a) * radius * lv,
          center.dy + math.sin(a) * radius * lv,
        );
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.close();
      canvas.drawPath(
        p,
        Paint()
          ..color = ReviewHudColors.cyan.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85,
      );
    }

    final dataPath = Path();
    for (var i = 0; i < axes.length; i++) {
      final a = -math.pi / 2 + (i * math.pi * 2) / axes.length;
      final tip = Offset(
        center.dx + math.cos(a) * radius,
        center.dy + math.sin(a) * radius,
      );
      canvas.drawLine(
        center,
        tip,
        Paint()
          ..color = ReviewHudColors.cyan.withValues(alpha: 0.15)
          ..strokeWidth = 0.8,
      );

      final v = axes[i].value.clamp(0.08, 1.0);
      final vPt = Offset(
        center.dx + math.cos(a) * radius * v,
        center.dy + math.sin(a) * radius * v,
      );
      if (i == 0) {
        dataPath.moveTo(vPt.dx, vPt.dy);
      } else {
        dataPath.lineTo(vPt.dx, vPt.dy);
      }

      final lblPt = Offset(
        center.dx + math.cos(a) * (radius + 14),
        center.dy + math.sin(a) * (radius + 12),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: axes[i].label,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            color: ReviewHudColors.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lblPt.dx - tp.width / 2, lblPt.dy - tp.height / 2));
      tp.dispose();
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()..color = ReviewHudColors.emerald.withValues(alpha: 0.24),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = ReviewHudColors.emerald
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _FiveAxisRadarPainter old) => old.axes != axes;
}

/// Biểu đồ 7 (Cột Phải): Đồng hồ vòng cung hiệu suất kép + Cảnh báo & Hoạt động tại tỉnh.
class ProvinceGaugesAndAlertsPanel extends StatelessWidget {
  const ProvinceGaugesAndAlertsPanel({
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
    final onTimePct = stats.onTimeRatePct ?? 0.0;
    final fleetPct = stats.fleetReadyRatePct ?? 0.0;
    final alerts = stats.scopedAlerts(snapshot.alerts).take(2).toList();
    final recentPoints = stats.points.take(3).toList(growable: false);

    return AdminSciFiPanel(
      title: 'ĐỒNG HỒ HIỆU SUẤT & CẢNH BÁO',
      subtitle: stats.geo.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final g1 = _ArcGaugeTile(
                label: 'Đúng hạn SLA',
                pct: stats.onTimeRatePct,
                detail:
                    '${formatAdminCount(math.max(0, stats.orderCount - stats.lateOrders))}/${formatAdminCount(stats.orderCount)}',
                color: ReviewHudColors.cyan,
                onTap: () => onNavigate(AdminSection.orders),
              );
              final g2 = _ArcGaugeTile(
                label: 'Đáp ứng Đội xe',
                pct: stats.fleetReadyRatePct,
                detail:
                    '${formatAdminCount(stats.readyDrivers)}/${formatAdminCount(stats.driverCount)} TX',
                color: ReviewHudColors.emerald,
                onTap: () => onNavigate(AdminSection.drivers),
              );
              if (box.maxWidth < 240) {
                return Column(
                  children: [g1, const SizedBox(height: 6), g2],
                );
              }
              return Row(
                children: [
                  Expanded(child: g1),
                  const SizedBox(width: 8),
                  Expanded(child: g2),
                ],
              );
            },
          ),
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final al in alerts)
              Container(
                margin: const EdgeInsets.only(bottom: 5),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xB8030D1E),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: ReviewHudColors.red.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: ReviewHudColors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${al.code != null ? '${al.code} · ' : ''}${al.message}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 10,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          Text(
            'HOẠT ĐỘNG TẠI ${stats.geo.name.toUpperCase()}',
            style: AppTextStyles.mono.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: ReviewHudColors.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          if (recentPoints.isEmpty)
            Text(
              'Chưa phát sinh điểm tọa độ tại ${stats.geo.name} trong kỳ này (SLA ${onTimePct.toStringAsFixed(0)}% · Đội xe ${fleetPct.toStringAsFixed(0)}%).',
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 10,
                color: ReviewHudColors.textSecondary,
              ),
            )
          else
            for (final pt in recentPoints)
              _ActivityRow(point: pt, onNavigate: onNavigate),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _QuickActionBtn(
                label: 'Đơn hàng ↗',
                primary: true,
                onTap: () => onNavigate(AdminSection.orders),
              ),
              _QuickActionBtn(
                label: 'Hành trình ↗',
                onTap: () => onNavigate(AdminSection.journeys),
              ),
              _QuickActionBtn(
                label: 'CSKH (${formatAdminCount(stats.ticketCount)}) ↗',
                onTap: () => onNavigate(AdminSection.monitoring),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArcGaugeTile extends StatelessWidget {
  const _ArcGaugeTile({
    required this.label,
    required this.pct,
    required this.detail,
    required this.color,
    required this.onTap,
  });

  final String label, detail;
  final double? pct;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(7),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x99030D1E),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(44),
                  painter: _MiniArcPainter(
                    ratio: pct == null ? 0.0 : (pct! / 100.0).clamp(0.0, 1.0),
                    color: color,
                  ),
                ),
                Text(
                  pct == null ? '—' : '${pct!.round()}%',
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 9.5,
                    color: ReviewHudColors.textSecondary,
                  ),
                ),
                Text(
                  pct == null ? '—' : '${pct!.toStringAsFixed(1)}%',
                  maxLines: 1,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 8.5,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _MiniArcPainter extends CustomPainter {
  const _MiniArcPainter({required this.ratio, required this.color});

  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - 4,
    );
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..color = const Color(0xFF0A2444)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round,
    );
    if (ratio > 0) {
      canvas.drawArc(
        rect,
        start,
        sweep * ratio,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniArcPainter old) =>
      old.ratio != ratio || old.color != color;
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.point, required this.onNavigate});

  final AdminTwinPoint point;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final (color, section, fallbackLabel) = switch (point.kind) {
      AdminTwinPointKind.order => (
        point.flag ? ReviewHudColors.red : ReviewHudColors.cyan,
        AdminSection.orders,
        AdminTwinStrings.mapOrders,
      ),
      AdminTwinPointKind.driver => (
        point.flag ? ReviewHudColors.amber : ReviewHudColors.emerald,
        AdminSection.journeys,
        AdminTwinStrings.mapDriverFree,
      ),
      AdminTwinPointKind.ticket => (
        point.flag ? ReviewHudColors.red : ReviewHudColors.violet,
        AdminSection.monitoring,
        AdminTwinStrings.mapTickets,
      ),
    };

    return InkWell(
      onTap: () => onNavigate(section),
      borderRadius: BorderRadius.circular(5),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 4),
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
                point.code ?? fallbackLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            Text(
              point.status != null
                  ? AdminTwinStrings.statusLabel(point.status!)
                  : fallbackLabel,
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

class _QuickActionBtn extends StatelessWidget {
  const _QuickActionBtn({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? const Color(0x3300E5FF) : const Color(0xCC092040),
    borderRadius: BorderRadius.circular(6),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: primary ? ReviewHudColors.cyan : ReviewHudColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: primary ? Colors.white : ReviewHudColors.cyan,
            letterSpacing: 0,
          ),
        ),
      ),
    ),
  );
}
