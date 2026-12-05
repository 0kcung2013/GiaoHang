import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../../support_transactions/utils/transaction_ui.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_snapshot.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../../../utils/admin_formatters.dart';
import '../admin_twin_panel.dart';
import 'admin_scifi_frame.dart';

/// CỘT PHẢI — Panel 5: 2 quả cầu chỉ số quy mô phát sáng (giống góc trên phải ảnh mẫu).
class AdminOrbStatsPanel extends StatelessWidget {
  const AdminOrbStatsPanel({
    required this.snapshot,
    required this.admin,
    required this.selectedProvince,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final AdminSnapshot? admin;
  final VietnamProvinceStats? selectedProvince;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final p = selectedProvince;
    final leftValue = formatAdminCount(
      p != null ? p.orderCount : (snapshot.totalOrders ?? admin?[AdminMetric.orders]),
    );
    final rightValue = p != null
        ? formatAdminCount(p.driverCount)
        : (snapshot.revenue == null
              ? formatAdminCount(admin?[AdminMetric.customers])
              : _compactVnd(snapshot.revenue!));
    final rightLabel = p != null
        ? 'Tài xế trong tỉnh'
        : (snapshot.revenue != null ? 'Doanh thu đã giao' : 'Khách hàng');

    return AdminSciFiPanel(
      title: 'QUY MÔ HỆ THỐNG',
      subtitle: p?.geo.name,
      child: Row(
        children: [
          Expanded(
            child: _TechOrbStat(
              icon: Icons.inventory_2_rounded,
              value: leftValue,
              label: p != null ? 'Đơn tại tỉnh' : 'Tổng đơn hàng',
              accent: ReviewHudColors.cyan,
              onTap: () => onNavigate(AdminSection.orders),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _TechOrbStat(
              icon: p != null
                  ? Icons.two_wheeler_rounded
                  : Icons.account_balance_wallet_rounded,
              value: rightValue,
              label: rightLabel,
              accent: ReviewHudColors.emerald,
              onTap: () => onNavigate(
                p != null ? AdminSection.drivers : AdminSection.transactions,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _compactVnd(int vnd) {
    if (vnd >= 1000000000) {
      return '${(vnd / 1000000000).toStringAsFixed(2)}Tỷ';
    }
    if (vnd >= 1000000) {
      return '${(vnd / 1000000).toStringAsFixed(2)}Tr';
    }
    return TransactionUi.money(vnd);
  }
}

class _TechOrbStat extends StatelessWidget {
  const _TechOrbStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      hoverColor: accent.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: 0.34),
                    const Color(0xFF061B3A),
                    const Color(0xFF030C1C),
                  ],
                ),
                border: Border.all(
                  color: accent.withValues(alpha: 0.78),
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 20, color: accent),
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
                      value,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                  Text(
                    label,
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
          ],
        ),
      ),
    ),
  );
}

/// CỘT PHẢI — Panel 6: 3 KPI mini + Biểu đồ Radar 5 trục phát sáng xanh ngọc
/// + Danh sách sự kiện/cảnh báo chấm sáng theo thời gian (khớp panel giữa-phải ảnh mẫu!).
class AdminRadarAndFeedPanel extends StatefulWidget {
  const AdminRadarAndFeedPanel({
    required this.snapshot,
    required this.selectedProvince,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final VietnamProvinceStats? selectedProvince;
  final ValueChanged<AdminSection> onNavigate;

  @override
  State<AdminRadarAndFeedPanel> createState() => _AdminRadarAndFeedPanelState();
}

class _AdminRadarAndFeedPanelState extends State<AdminRadarAndFeedPanel> {
  bool _showAlerts = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.snapshot;
    final p = widget.selectedProvince;

    final totalDrivers = p != null ? p.driverCount : s.approvedDrivers;
    final onlineDrivers = p != null ? p.readyDrivers : s.onlineDrivers;
    final abnormalCount = p != null
        ? (p.lateOrders + p.overdueTickets)
        : s.actionableAlerts.length;

    // 5 chỉ số chuẩn hóa [0..1] cho Radar Chart từ dữ liệu thật
    final successScore = ((p?.successRatePct ?? s.successRatePct ?? 0) / 100)
        .clamp(0.0, 1.0);
    final totalOrd = p != null ? p.orderCount : (s.totalOrders ?? 0);
    final lateOrd = p != null ? p.lateOrders : (s.lateOrders ?? 0);
    final onTimeScore = totalOrd > 0
        ? (1.0 - (lateOrd / totalOrd)).clamp(0.0, 1.0)
        : 0.0;
    final ratingScore = s.avgRating != null
        ? (s.avgRating! / 5.0).clamp(0.0, 1.0)
        : 0.0;
    final readyScore = (s.approvedDrivers ?? 0) > 0
        ? ((s.onlineDrivers ?? 0) / s.approvedDrivers!).clamp(0.0, 1.0)
        : 0.0;
    final openTickets = s.liveOpenHumanTickets ?? 0;
    final overdueTickets = s.liveOverdueHumanTickets ?? 0;
    final slaScore = openTickets > 0
        ? (1.0 - (overdueTickets / openTickets)).clamp(0.0, 1.0)
        : 1.0;

    final axes = [
      (label: 'Thành công', ratio: successScore),
      (label: 'Đúng hạn', ratio: onTimeScore),
      (label: 'Đánh giá', ratio: ratingScore),
      (label: 'Sẵn sàng', ratio: readyScore),
      (label: 'SLA', ratio: slaScore),
    ];

    final alerts = s.actionableAlerts;
    final feed = s.feed;

    return AdminSciFiPanel(
      title: 'CHẤT LƯỢNG & SỰ KIỆN',
      subtitle: p?.geo.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 3 KPI mini ở đỉnh giống ảnh mẫu
          Row(
            children: [
              Expanded(
                child: _MiniIconKpi(
                  icon: Icons.radar_rounded,
                  value: formatAdminCount(totalDrivers),
                  label: p != null ? 'Tài xế tỉnh' : 'Tổng tài xế',
                  color: ReviewHudColors.cyan,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MiniIconKpi(
                  icon: Icons.check_circle_outline_rounded,
                  value: formatAdminCount(onlineDrivers),
                  label: p != null ? 'Sẵn sàng' : 'Hoạt động',
                  color: ReviewHudColors.emerald,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MiniIconKpi(
                  icon: Icons.warning_amber_rounded,
                  value: formatAdminCount(abnormalCount),
                  label: 'Bất thường',
                  color: abnormalCount > 0
                      ? ReviewHudColors.red
                      : ReviewHudColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Nửa dưới: Trái = Biểu đồ Radar 5 trục, Phải = Dòng sự kiện & cảnh báo
          LayoutBuilder(
            builder: (context, box) {
              final radarWidget = SizedBox(
                height: 132,
                child: CustomPaint(
                  painter: _PentagonRadarPainter(axes: axes),
                ),
              );
              final feedWidget = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MiniTab(
                          label: AdminTwinStrings.feedTitle,
                          short: 'Sự kiện',
                          selected: !_showAlerts,
                          color: ReviewHudColors.cyan,
                          onTap: () => setState(() => _showAlerts = false),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _MiniTab(
                          label: AdminTwinStrings.alertsTitle,
                          short: 'Cảnh báo (${alerts.length})',
                          selected: _showAlerts,
                          color: alerts.isNotEmpty
                              ? ReviewHudColors.red
                              : ReviewHudColors.emerald,
                          onTap: () => setState(() => _showAlerts = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_showAlerts)
                    if (alerts.isEmpty)
                      const AdminTwinNote(AdminTwinStrings.alertsEmpty)
                    else
                      for (final a in alerts.take(4))
                        _DotFeedLine(
                          dotColor: a.rank <= 1
                              ? ReviewHudColors.red
                              : ReviewHudColors.amber,
                          time: _hhmm(a.at),
                          text: a.code != null
                              ? '${a.code} · ${a.message}'
                              : a.message,
                          onTap: () => widget.onNavigate(AdminSection.monitoring),
                        )
                  else if (feed.isEmpty)
                    const AdminTwinNote(AdminTwinStrings.feedEmpty)
                  else
                    for (final f in feed.take(4))
                      _DotFeedLine(
                        dotColor: f.kind == 'risk'
                            ? ReviewHudColors.red
                            : (f.kind == 'ticket'
                                  ? ReviewHudColors.amber
                                  : ReviewHudColors.cyan),
                        time: _hhmm(f.at),
                        text:
                            '${f.code ?? f.title} · ${f.status != null ? AdminTwinStrings.statusLabel(f.status!) : f.title}',
                        onTap: () => widget.onNavigate(
                          f.kind == 'order'
                              ? AdminSection.orders
                              : AdminSection.monitoring,
                        ),
                      ),
                ],
              );

              if (box.maxWidth < 290) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    radarWidget,
                    const SizedBox(height: 8),
                    feedWidget,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 10, child: radarWidget),
                  const SizedBox(width: 8),
                  Expanded(flex: 12, child: feedWidget),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static String _hhmm(DateTime? dt) {
    if (dt == null) return '--:--';
    final vn = dt.toUtc().add(const Duration(hours: 7));
    final h = vn.hour.toString().padLeft(2, '0');
    final m = vn.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _PentagonRadarPainter extends CustomPainter {
  const _PentagonRadarPainter({required this.axes});
  final List<({String label, double ratio})> axes;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 2);
    final radius = math.min(size.width, size.height) * 0.33;
    final n = axes.length;

    // 3 vòng mạng nhện ngũ giác đồng tâm
    final webPaint = Paint()
      ..color = const Color(0x3600D8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    for (var ring = 1; ring <= 3; ring++) {
      final r = radius * (ring / 3);
      final p = Path();
      for (var i = 0; i < n; i++) {
        final a = -math.pi / 2 + (i * 2 * math.pi / n);
        final pt = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r);
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.close();
      canvas.drawPath(p, webPaint);
    }

    // Các trục tỏa từ tâm + nhãn ngoài
    final dataPath = Path();
    final dataPts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + (i * 2 * math.pi / n);
      final end = Offset(
        center.dx + math.cos(a) * radius,
        center.dy + math.sin(a) * radius,
      );
      canvas.drawLine(center, end, webPaint);

      final v = axes[i].ratio.clamp(0.12, 1.0);
      final dp = Offset(
        center.dx + math.cos(a) * radius * v,
        center.dy + math.sin(a) * radius * v,
      );
      dataPts.add(dp);
      if (i == 0) {
        dataPath.moveTo(dp.dx, dp.dy);
      } else {
        dataPath.lineTo(dp.dx, dp.dy);
      }

      // Nhãn trục + điểm %
      final lx = center.dx + math.cos(a) * (radius + 17);
      final ly = center.dy + math.sin(a) * (radius + 14);
      final tp = TextPainter(
        text: TextSpan(
          text: '${(axes[i].ratio * 100).round()}%\n${axes[i].label}',
          style: const TextStyle(
            fontSize: 8.2,
            height: 1.15,
            color: ReviewHudColors.textSecondary,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lx - tp.width / 2, ly - tp.height / 2));
    }
    dataPath.close();

    // Đa giác dữ liệu màu xanh ngọc phát sáng (giống hệt ảnh mẫu!)
    canvas.drawPath(
      dataPath,
      Paint()..color = ReviewHudColors.emerald.withValues(alpha: 0.28),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = ReviewHudColors.emerald
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    for (final pt in dataPts) {
      canvas.drawCircle(pt, 2.6, Paint()..color = const Color(0xFFB4FFE2));
    }
  }

  @override
  bool shouldRepaint(covariant _PentagonRadarPainter old) => old.axes != axes;
}

class _MiniTab extends StatelessWidget {
  const _MiniTab({
    required this.label,
    required this.short,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label, short;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : const Color(0x66040D1E),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.7) : ReviewHudColors.borderSubtle,
          ),
        ),
        child: Text(
          short,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTextStyles.mono.copyWith(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: selected ? color : ReviewHudColors.textMuted,
          ),
        ),
      ),
    ),
  );
}

class _DotFeedLine extends StatelessWidget {
  const _DotFeedLine({
    required this.dotColor,
    required this.time,
    required this.text,
    required this.onTap,
  });

  final Color dotColor;
  final String time, text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 2),
      child: Row(
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            time,
            style: AppTextStyles.mono.copyWith(
              fontSize: 9,
              color: ReviewHudColors.cyan,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 10,
                color: ReviewHudColors.text,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// CỘT PHẢI — Panel 7: 3 KPI đánh giá + 2 đồng hồ vòng cung phát sáng Cyan & Xanh ngọc
/// (khớp panel góc dưới phải trong ảnh mẫu!).
class AdminRadialGaugesPanel extends StatelessWidget {
  const AdminRadialGaugesPanel({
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
    final successPct = p != null
        ? (p.onTimeRatePct ?? 0.0)
        : (snapshot.successRatePct ?? 0.0);
    final successLabel = p != null ? 'Đúng hạn tỉnh' : 'Tỷ lệ thành công';
    final successNum = p != null
        ? math.max(0, p.orderCount - p.lateOrders)
        : (snapshot.deliveredCount ?? 0);
    final successDen = p != null ? p.orderCount : (snapshot.totalOrders ?? 0);

    final fleetNum = p != null ? p.readyDrivers : (snapshot.onlineDrivers ?? 0);
    final fleetDen = p != null ? p.driverCount : (snapshot.approvedDrivers ?? 0);
    final fleetPct = fleetDen > 0 ? (fleetNum * 100.0 / fleetDen) : 0.0;

    return AdminSciFiPanel(
      title: 'HIỆU SUẤT & ĐÁNH GIÁ',
      subtitle: p?.geo.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _MiniIconKpi(
                  icon: Icons.reviews_outlined,
                  value: formatAdminCount(snapshot.totalReviews),
                  label: 'Đánh giá',
                  color: ReviewHudColors.cyan,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MiniIconKpi(
                  icon: Icons.star_rounded,
                  value: snapshot.avgRating == null
                      ? '—'
                      : snapshot.avgRating!.toStringAsFixed(1),
                  label: 'Điểm TB',
                  color: ReviewHudColors.emerald,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MiniIconKpi(
                  icon: Icons.report_problem_outlined,
                  value: formatAdminCount(snapshot.lowRatingReviews),
                  label: 'Điểm 1–3★',
                  color: (snapshot.lowRatingReviews ?? 0) > 0
                      ? ReviewHudColors.red
                      : ReviewHudColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final left = _RadialArcBlock(
                title: successLabel,
                percent: successPct,
                line1: 'Đạt: $successNum',
                line2: 'Tổng: $successDen',
                color: ReviewHudColors.cyan,
                onTap: () => onNavigate(AdminSection.orders),
              );
              final right = _RadialArcBlock(
                title: 'Đội xe sẵn sàng',
                percent: fleetPct,
                line1: 'Online: $fleetNum',
                line2: 'Tổng: $fleetDen',
                color: ReviewHudColors.emerald,
                onTap: () => onNavigate(AdminSection.drivers),
              );
              if (box.maxWidth < 260) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [left, const SizedBox(height: 10), right],
                );
              }
              return Row(
                children: [
                  Expanded(child: left),
                  const SizedBox(width: 8),
                  Expanded(child: right),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MiniIconKpi extends StatelessWidget {
  const _MiniIconKpi({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.14),
          border: Border.all(color: color.withValues(alpha: 0.65)),
        ),
        child: Icon(icon, size: 13, color: color),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.mono.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.1,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 9,
                color: ReviewHudColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RadialArcBlock extends StatelessWidget {
  const _RadialArcBlock({
    required this.title,
    required this.percent,
    required this.line1,
    required this.line2,
    required this.color,
    required this.onTap,
  });

  final String title, line1, line2;
  final double percent;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0x88041227),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.mono.copyWith(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: ReviewHudColors.text,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size.square(56),
                    painter: _ArcGaugePainter(
                      ratio: (percent / 100.0).clamp(0.0, 1.0),
                      color: color,
                    ),
                  ),
                  Text(
                    '${percent.toStringAsFixed(0)}%',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 11.5,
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
                children: [
                  Text(
                    line1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    line2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 9.5,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ArcGaugePainter extends CustomPainter {
  const _ArcGaugePainter({required this.ratio, required this.color});
  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: r);
    const start = math.pi * 0.75;
    const sweepTotal = math.pi * 1.5;

    // Rãnh nền
    canvas.drawArc(
      rect,
      start,
      sweepTotal,
      false,
      Paint()
        ..color = const Color(0xFF0A2444)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    if (ratio > 0) {
      // Hào quang mềm
      canvas.drawArc(
        rect,
        start,
        sweepTotal * ratio,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.0
          ..strokeCap = StrokeCap.round,
      );
      // Cung chính sắc nét
      canvas.drawArc(
        rect,
        start,
        sweepTotal * ratio,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter old) =>
      old.ratio != ratio || old.color != color;
}
