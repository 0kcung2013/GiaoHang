import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../../../utils/admin_formatters.dart';
import '../admin_twin_panel.dart';
import 'admin_scifi_frame.dart';

/// CỘT TRÁI — Panel 1: Ma trận giám sát 2×2 với huy hiệu tròn ngoặc HUD phát sáng
/// (khớp bố cục góc trên trái trong ảnh mẫu: Bình thường / Cảnh báo / Chờ xử lý / CSKH).
class AdminMonitorMatrixPanel extends StatelessWidget {
  const AdminMonitorMatrixPanel({
    required this.snapshot,
    required this.selectedProvince,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats? selectedProvince;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final p = selectedProvince;
    final items = [
      (
        icon: Icons.verified_rounded,
        value: formatAdminCount(
          p != null ? p.inProgressOrders : snapshot.inProgress,
        ),
        label: 'Đang giao',
        color: ReviewHudColors.emerald,
        target: AdminSection.orders,
      ),
      (
        icon: Icons.notifications_active_rounded,
        value: formatAdminCount(
          p != null ? p.lateOrders : snapshot.actionableAlerts.length,
        ),
        label: p != null ? 'Đơn trễ hạn' : 'Cảnh báo mở',
        color: ReviewHudColors.red,
        target: AdminSection.monitoring,
      ),
      (
        icon: Icons.hourglass_top_rounded,
        value: formatAdminCount(
          p != null ? p.waitingOrders : snapshot.waitingPickup,
        ),
        label: 'Chờ phân công',
        color: ReviewHudColors.amber,
        target: AdminSection.orders,
      ),
      (
        icon: Icons.support_agent_rounded,
        value: formatAdminCount(
          p != null ? p.ticketCount : snapshot.liveOpenHumanTickets,
        ),
        label: 'Hồ sơ CSKH',
        color: ReviewHudColors.cyan,
        target: AdminSection.monitoring,
      ),
    ];

    return AdminSciFiPanel(
      title: 'GIÁM SÁT VẬN HÀNH',
      subtitle: p?.geo.name,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _BracketBadgeMetric(
                  item: items[0],
                  onTap: () => onNavigate(items[0].target),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BracketBadgeMetric(
                  item: items[1],
                  onTap: () => onNavigate(items[1].target),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BracketBadgeMetric(
                  item: items[2],
                  onTap: () => onNavigate(items[2].target),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BracketBadgeMetric(
                  item: items[3],
                  onTap: () => onNavigate(items[3].target),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BracketBadgeMetric extends StatelessWidget {
  const _BracketBadgeMetric({required this.item, required this.onTap});

  final ({
    IconData icon,
    String value,
    String label,
    Color color,
    AdminSection target,
  })
  item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      hoverColor: item.color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            CustomPaint(
              painter: _MiniBracketPainter(color: item.color),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        item.color.withValues(alpha: 0.32),
                        const Color(0xFF04142B),
                      ],
                    ),
                    border: Border.all(
                      color: item.color.withValues(alpha: 0.8),
                      width: 1.4,
                    ),
                  ),
                  child: Icon(item.icon, size: 17, color: item.color),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item.value,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: item.color,
                      ),
                    ),
                  ),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 10.5,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MiniBracketPainter extends CustomPainter {
  const _MiniBracketPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    const c = 6.0;
    canvas.drawLine(Offset.zero, const Offset(c, 0), paint);
    canvas.drawLine(Offset.zero, const Offset(0, c), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width - c, 0), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, c), paint);
    canvas.drawLine(Offset(0, size.height), Offset(c, size.height), paint);
    canvas.drawLine(Offset(0, size.height), Offset(0, size.height - c), paint);
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - c, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - c),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniBracketPainter old) => old.color != color;
}

/// CỘT TRÁI — Panel 2: Biểu đồ vùng sóng kép mượt phát sáng (Dual Smooth Area Spline)
/// khớp biểu đồ giữa-trái trong ảnh mẫu.
class AdminDualWaveChartPanel extends StatelessWidget {
  const AdminDualWaveChartPanel({
    required this.snapshot,
    required this.selectedProvince,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats? selectedProvince;

  @override
  Widget build(BuildContext context) {
    final hours = selectedProvince != null
        ? selectedProvince!.hourly
        : snapshot.hourly;

    // Gom 24 giờ thành 8 mốc 3-giờ cho đường cong spline thật mềm mại giống ảnh mẫu.
    final labels = const [
      '00h',
      '03h',
      '06h',
      '09h',
      '12h',
      '15h',
      '18h',
      '21h',
    ];
    final seriesA = List<double>.filled(8, 0);
    final seriesB = List<double>.filled(8, 0);
    for (final h in hours) {
      final idx = (h.hour ~/ 3).clamp(0, 7);
      seriesA[idx] += h.orders.toDouble();
      seriesB[idx] += h.tickets.toDouble();
    }
    final hasAny = seriesA.any((v) => v > 0) || seriesB.any((v) => v > 0);

    return AdminSciFiPanel(
      title: AdminTwinStrings.hourlyTitle,
      subtitle: selectedProvince?.geo.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              AdminTwinLegendDot(
                color: ReviewHudColors.cyan,
                label: AdminTwinStrings.hourlyOrders,
              ),
              AdminTwinLegendDot(
                color: ReviewHudColors.emerald,
                label: AdminTwinStrings.hourlyTickets,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!hasAny)
            const SizedBox(
              height: 128,
              child: Center(child: AdminTwinNote(AdminTwinStrings.noData)),
            )
          else ...[
            SizedBox(
              height: 128,
              child: CustomPaint(
                painter: _DualWavePainter(seriesA: seriesA, seriesB: seriesB),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final l in labels)
                  Text(
                    l,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 9,
                      color: ReviewHudColors.textMuted,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DualWavePainter extends CustomPainter {
  const _DualWavePainter({required this.seriesA, required this.seriesB});
  final List<double> seriesA;
  final List<double> seriesB;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 24.0;
    const topPad = 8.0;
    const bottomPad = 4.0;
    final chartW = math.max(20.0, size.width - leftPad - 4);
    final chartH = math.max(20.0, size.height - topPad - bottomPad);

    final rawMax = math.max(
      seriesA.fold<double>(0, math.max),
      seriesB.fold<double>(0, math.max),
    );
    final peak = math.max(1.0, rawMax * 1.15);

    // Lưới ngang + nhãn trục Y
    final gridPaint = Paint()
      ..color = const Color(0x1E00D4FF)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartH * (i / 3);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final val = ((1 - i / 3) * peak).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$val',
          style: const TextStyle(
            fontSize: 8.5,
            color: ReviewHudColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    _drawWave(
      canvas,
      seriesA,
      peak: peak,
      leftPad: leftPad,
      topPad: topPad,
      chartW: chartW,
      chartH: chartH,
      color: ReviewHudColors.cyan,
    );
    _drawWave(
      canvas,
      seriesB,
      peak: peak,
      leftPad: leftPad,
      topPad: topPad,
      chartW: chartW,
      chartH: chartH,
      color: ReviewHudColors.emerald,
    );
  }

  void _drawWave(
    Canvas canvas,
    List<double> values, {
    required double peak,
    required double leftPad,
    required double topPad,
    required double chartW,
    required double chartH,
    required Color color,
  }) {
    if (values.length < 2) return;
    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = leftPad + (i / (values.length - 1)) * chartW;
      final y = topPad + chartH * (1.0 - (values[i] / peak).clamp(0.0, 1.0));
      pts.add(Offset(x, y));
    }

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      line.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    final baseY = topPad + chartH;
    final area = Path.from(line)
      ..lineTo(pts.last.dx, baseY)
      ..lineTo(pts.first.dx, baseY)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.42),
            color.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH)),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    for (final p in pts) {
      canvas.drawCircle(p, 3.8, Paint()..color = color.withValues(alpha: 0.3));
      canvas.drawCircle(p, 2.0, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _DualWavePainter old) =>
      !listEquals(old.seriesA, seriesA) || !listEquals(old.seriesB, seriesB);
}

/// CỘT TRÁI — Panel 3: Biểu đồ cột nhóm 3 màu bo tròn đỉnh (Vàng kim / Xanh ngọc / Cyan)
/// khớp biểu đồ góc dưới trái trong ảnh mẫu.
class AdminGroupedBarPanel extends StatelessWidget {
  const AdminGroupedBarPanel({
    required this.snapshot,
    required this.selectedProvince,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats? selectedProvince;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final p = selectedProvince;
    // 5 nhóm trạng thái/phân khúc rõ ràng từ dữ liệu thật
    final groups = p != null
        ? [
            (
              label: 'Đã giao',
              a: p.deliveredOrders,
              b: p.inProgressOrders,
              c: p.waitingOrders,
            ),
            (
              label: 'Rủi ro',
              a: p.lateOrders,
              b: p.cancelledOrders,
              c: p.ticketCount,
            ),
            (
              label: 'Tài xế',
              a: p.driverCount,
              b: p.readyDrivers,
              c: p.busyDrivers,
            ),
            (
              label: 'Hàng',
              a: p.categories.isNotEmpty ? p.categories[0].count : 0,
              b: p.categories.length > 1 ? p.categories[1].count : 0,
              c: p.categories.length > 2 ? p.categories[2].count : 0,
            ),
          ]
        : [
            (
              label: 'Hoàn tất',
              a: snapshot.deliveredCount ?? 0,
              b: snapshot.inProgress ?? 0,
              c: snapshot.waitingPickup ?? 0,
            ),
            (
              label: 'Chú ý',
              a: snapshot.lateOrders ?? 0,
              b: snapshot.cancelledReturned ?? 0,
              c: snapshot.liveOpenHumanTickets ?? 0,
            ),
            (
              label: 'Thanh toán',
              a: snapshot.payments.isNotEmpty ? snapshot.payments[0].count : 0,
              b: snapshot.payments.length > 1 ? snapshot.payments[1].count : 0,
              c: snapshot.payments.length > 2 ? snapshot.payments[2].count : 0,
            ),
            (
              label: 'Mặt hàng',
              a: snapshot.topCargo.isNotEmpty ? snapshot.topCargo[0].count : 0,
              b: snapshot.topCargo.length > 1 ? snapshot.topCargo[1].count : 0,
              c: snapshot.topCargo.length > 2 ? snapshot.topCargo[2].count : 0,
            ),
            (
              label: 'Đội xe',
              a: snapshot.approvedDrivers ?? 0,
              b: snapshot.onlineDrivers ?? 0,
              c: snapshot.readyDrivers ?? 0,
            ),
          ];

    final hasData = groups.any((g) => g.a > 0 || g.b > 0 || g.c > 0);

    return AdminSciFiPanel(
      title: AdminTwinStrings.statusTitle,
      subtitle: p?.geo.name,
      trailing: InkWell(
        onTap: () => onNavigate(AdminSection.orders),
        child: Text(
          AdminTwinStrings.open,
          style: AppTextStyles.mono.copyWith(
            fontSize: 9.5,
            color: ReviewHudColors.cyan,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              AdminTwinLegendDot(color: Color(0xFFF5C542), label: 'Nhóm chính'),
              AdminTwinLegendDot(color: Color(0xFF2CE5A7), label: 'Đang chạy'),
              AdminTwinLegendDot(color: Color(0xFF00D8FF), label: 'Bổ sung'),
            ],
          ),
          const SizedBox(height: 8),
          if (!hasData)
            const SizedBox(
              height: 124,
              child: Center(child: AdminTwinNote(AdminTwinStrings.noData)),
            )
          else ...[
            SizedBox(
              height: 124,
              child: CustomPaint(painter: _GroupedBarPainter(groups: groups)),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                for (final g in groups)
                  Expanded(
                    child: Text(
                      g.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 9,
                        color: ReviewHudColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupedBarPainter extends CustomPainter {
  const _GroupedBarPainter({required this.groups});
  final List<({String label, int a, int b, int c})> groups;

  static const _colors = [
    [Color(0xFFFFD86B), Color(0xFFE08E0B)], // Vàng kim
    [Color(0xFF47F5B8), Color(0xFF0CA678)], // Xanh ngọc
    [Color(0xFF4CEEFF), Color(0xFF0077B6)], // Cyan
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 24.0;
    const topPad = 8.0;
    final chartW = math.max(20.0, size.width - leftPad - 4);
    final chartH = math.max(20.0, size.height - topPad - 2);

    var peak = 1;
    for (final g in groups) {
      peak = math.max(peak, math.max(g.a, math.max(g.b, g.c)));
    }

    final gridPaint = Paint()
      ..color = const Color(0x1E00D4FF)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartH * (i / 3);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final val = ((1 - i / 3) * peak).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$val',
          style: const TextStyle(
            fontSize: 8.5,
            color: ReviewHudColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final slotW = chartW / math.max(1, groups.length);
    final barW = (slotW * 0.21).clamp(4.0, 10.0);
    const gap = 2.5;

    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      final vals = [g.a, g.b, g.c];
      final groupCenter = leftPad + i * slotW + slotW / 2;
      final totalBarW = barW * 3 + gap * 2;
      final startX = groupCenter - totalBarW / 2;

      for (var k = 0; k < 3; k++) {
        final v = vals[k];
        if (v <= 0) continue;
        final h = math.max(4.0, (v / peak) * (chartH - 4));
        final rect = Rect.fromLTWH(
          startX + k * (barW + gap),
          topPad + chartH - h,
          barW,
          h,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: Radius.circular(barW / 2),
            topRight: Radius.circular(barW / 2),
          ),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _colors[k],
            ).createShader(rect),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter old) =>
      !listEquals(old.groups, groups);
}
