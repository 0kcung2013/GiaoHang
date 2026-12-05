import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_twin_strings.dart';
import '../../models/admin_section.dart';
import '../../models/admin_twin_snapshot.dart';
import '../../utils/admin_formatters.dart';
import 'admin_twin_panel.dart';

/// Khối phân tích biểu đồ & điều phối toàn diện cho Admin Digital Twin.
class AdminTwinAnalyticsGrid extends StatelessWidget {
  const AdminTwinAnalyticsGrid({
    required this.snapshot,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final ValueChanged<AdminSection> onNavigate;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AdminTwinRow(
        flexes: const [12, 10],
        children: [
          AdminTwinPanel(
            title: AdminTwinStrings.hourlyTitle,
            icon: Icons.show_chart_rounded,
            trailing: const Wrap(
              spacing: 10,
              children: [
                AdminTwinLegendDot(
                  color: ReviewHudColors.cyan,
                  label: AdminTwinStrings.hourlyOrders,
                ),
                AdminTwinLegendDot(
                  color: ReviewHudColors.amber,
                  label: AdminTwinStrings.hourlyTickets,
                ),
              ],
            ),
            child: _HourlyBarChart(hours: snapshot.hourly),
          ),
          AdminTwinPanel(
            title: AdminTwinStrings.statusTitle,
            icon: Icons.donut_large_rounded,
            trailing: TextButton(
              onPressed: () => onNavigate(AdminSection.orders),
              child: const Text(AdminTwinStrings.open),
            ),
            child: _OrderStatusBreakdown(snapshot: snapshot),
          ),
        ],
      ),
      const SizedBox(height: 12),
      AdminTwinRow(
        flexes: const [1, 1, 1],
        breakpoint: 960,
        children: [
          AdminTwinPanel(
            title: AdminTwinStrings.paymentsTitle,
            icon: Icons.payments_outlined,
            trailing: TextButton(
              onPressed: () => onNavigate(AdminSection.transactions),
              child: const Text(AdminTwinStrings.open),
            ),
            child: _RankedBarList(
              items: snapshot.payments,
              labelOf: AdminTwinStrings.payment,
              palette: const [
                ReviewHudColors.emerald,
                ReviewHudColors.cyan,
                ReviewHudColors.violet,
                ReviewHudColors.blue,
              ],
            ),
          ),
          AdminTwinPanel(
            title: AdminTwinStrings.cargoTitle,
            icon: Icons.category_outlined,
            child: _RankedBarList(
              items: snapshot.topCargo,
              labelOf: AdminTwinStrings.cargo,
              palette: const [
                ReviewHudColors.cyan,
                ReviewHudColors.blue,
                ReviewHudColors.amber,
                ReviewHudColors.emerald,
                ReviewHudColors.violet,
              ],
            ),
          ),
          AdminTwinPanel(
            title: AdminTwinStrings.riskTitle,
            icon: Icons.shield_outlined,
            trailing: TextButton(
              onPressed: () => onNavigate(AdminSection.monitoring),
              child: const Text(AdminTwinStrings.open),
            ),
            child: _RankedBarList(
              items: snapshot.riskCategories,
              labelOf: AdminTwinStrings.risk,
              palette: const [
                ReviewHudColors.red,
                ReviewHudColors.amber,
                ReviewHudColors.violet,
                ReviewHudColors.blue,
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      AdminTwinRow(
        flexes: const [1, 1, 1],
        breakpoint: 960,
        children: [
          AdminTwinPanel(
            title: AdminTwinStrings.vehiclesTitle,
            icon: Icons.two_wheeler_rounded,
            trailing: TextButton(
              onPressed: () => onNavigate(AdminSection.drivers),
              child: const Text(AdminTwinStrings.open),
            ),
            child: _RankedBarList(
              items: snapshot.vehicles,
              labelOf: AdminTwinStrings.vehicle,
              palette: const [
                ReviewHudColors.amber,
                ReviewHudColors.cyan,
                ReviewHudColors.emerald,
              ],
            ),
          ),
          AdminTwinPanel(
            title: AdminTwinStrings.reviewsTitle,
            icon: Icons.star_outline_rounded,
            trailing: TextButton(
              onPressed: () => onNavigate(AdminSection.reviews),
              child: const Text(AdminTwinStrings.open),
            ),
            child: _QualitySummary(snapshot: snapshot),
          ),
          AdminTwinPanel(
            title: AdminTwinStrings.casesTitle,
            icon: Icons.support_agent_rounded,
            trailing: TextButton(
              onPressed: () => onNavigate(AdminSection.monitoring),
              child: const Text(AdminTwinStrings.open),
            ),
            child: _CaseStatsSummary(snapshot: snapshot),
          ),
        ],
      ),
    ],
  );
}

class _HourlyBarChart extends StatelessWidget {
  const _HourlyBarChart({required this.hours});
  final List<AdminTwinHour> hours;

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return const AdminTwinNote(AdminTwinStrings.noData);
    final peak = hours.fold<int>(
      1,
      (m, h) => math.max(m, math.max(h.orders, h.tickets)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 150,
          child: CustomPaint(
            painter: _HourlyPainter(hours: hours, peak: peak),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in const ['00h', '06h', '12h', '18h', '23h'])
              Text(
                label,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 9.5,
                  color: ReviewHudColors.textMuted,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HourlyPainter extends CustomPainter {
  const _HourlyPainter({required this.hours, required this.peak});
  final List<AdminTwinHour> hours;
  final int peak;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = ReviewHudColors.borderSubtle
      ..strokeWidth = 0.8;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slot = size.width / math.max(1, hours.length);
    final barW = (slot * 0.56).clamp(3.0, 12.0);
    final ticketPts = <Offset>[];

    for (var i = 0; i < hours.length; i++) {
      final item = hours[i];
      final cx = i * slot + slot / 2;
      final orderH = (item.orders / peak) * (size.height - 10);
      if (orderH > 0) {
        final rect = Rect.fromLTWH(
          cx - barW / 2,
          size.height - orderH,
          barW,
          orderH,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [ReviewHudColors.cyan, Color(0x3300E5FF)],
            ).createShader(rect),
        );
      }
      final ty = size.height - 4 - (item.tickets / peak) * (size.height - 14);
      ticketPts.add(Offset(cx, ty));
    }

    if (ticketPts.length > 1) {
      final line = Path()..moveTo(ticketPts.first.dx, ticketPts.first.dy);
      for (final p in ticketPts.skip(1)) {
        line.lineTo(p.dx, p.dy);
      }
      final area = Path.from(line)
        ..lineTo(ticketPts.last.dx, size.height)
        ..lineTo(ticketPts.first.dx, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x30F59E0B), Color(0x00F59E0B)],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = ReviewHudColors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round,
      );
      for (var i = 0; i < hours.length; i++) {
        if (hours[i].tickets > 0) {
          canvas.drawCircle(
            ticketPts[i],
            2.6,
            Paint()..color = ReviewHudColors.amber,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyPainter oldDelegate) =>
      oldDelegate.hours != hours || oldDelegate.peak != peak;
}

class _OrderStatusBreakdown extends StatelessWidget {
  const _OrderStatusBreakdown({required this.snapshot});
  final AdminTwinSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final rows = <(String key, int? count, Color color)>[
      ('waiting_pickup', snapshot.waitingPickup, ReviewHudColors.amber),
      ('in_progress', snapshot.inProgress, ReviewHudColors.blue),
      ('delivered', snapshot.deliveredCount, ReviewHudColors.emerald),
      ('late', snapshot.lateOrders, ReviewHudColors.red),
      ('cancelled_returned', snapshot.cancelledReturned, ReviewHudColors.slate),
    ];
    final total = rows.fold<int>(0, (s, r) => s + (r.$2 ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            child: total <= 0
                ? Container(color: ReviewHudColors.border)
                : Row(
                    children: [
                      for (final row in rows)
                        if ((row.$2 ?? 0) > 0)
                          Expanded(
                            flex: row.$2!,
                            child: Container(color: row.$3),
                          ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        for (final row in rows) ...[
          Row(
            children: [
              Expanded(
                child: AdminTwinLegendDot(
                  color: row.$3,
                  label: AdminTwinStrings.statusLabels[row.$1] ?? row.$1,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatAdminCount(row.$2)}${total > 0 && row.$2 != null ? ' (${((row.$2! / total) * 100).round()}%)' : ''}',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: row.$3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _RankedBarList extends StatelessWidget {
  const _RankedBarList({
    required this.items,
    required this.labelOf,
    required this.palette,
  });

  final List<AdminTwinKeyCount> items;
  final String Function(String) labelOf;
  final List<Color> palette;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const AdminTwinNote(AdminTwinStrings.noData);
    final total = items.fold<int>(0, (s, e) => s + e.count);
    final peak = items.fold<int>(1, (m, e) => e.count > m ? e.count : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length && i < 5; i++) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  labelOf(items[i].key),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: ReviewHudColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatAdminCount(items[i].count)} (${total == 0 ? 0 : ((items[i].count / total) * 100).round()}%)',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: palette[i % palette.length],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 5,
              color: ReviewHudColors.surfaceSubtle,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (items[i].count / peak).clamp(0.06, 1.0),
                child: Container(color: palette[i % palette.length]),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _QualitySummary extends StatelessWidget {
  const _QualitySummary({required this.snapshot});
  final AdminTwinSnapshot snapshot;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _StatLine(
        label: 'Điểm đánh giá TB',
        value: snapshot.avgRating == null
            ? '—'
            : '${snapshot.avgRating!.toStringAsFixed(2)} ★',
        color: ReviewHudColors.amber,
      ),
      _StatLine(
        label: 'Tổng lượt đánh giá',
        value: formatAdminCount(snapshot.totalReviews),
        color: ReviewHudColors.cyan,
      ),
      _StatLine(
        label: 'Đánh giá thấp (1–3 ★)',
        value: formatAdminCount(snapshot.lowRatingReviews),
        color: (snapshot.lowRatingReviews ?? 0) > 0
            ? ReviewHudColors.red
            : ReviewHudColors.emerald,
      ),
      _StatLine(
        label: 'Hồ sơ đánh giá chờ xử lý',
        value: formatAdminCount(snapshot.pendingReviewCases),
        color: (snapshot.pendingReviewCases ?? 0) > 0
            ? ReviewHudColors.amber
            : ReviewHudColors.emerald,
      ),
    ],
  );
}

class _CaseStatsSummary extends StatelessWidget {
  const _CaseStatsSummary({required this.snapshot});
  final AdminTwinSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot.supportCases;
    final r = snapshot.riskCases;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatLine(
          label: 'Hồ sơ CSKH đang mở',
          value: formatAdminCount(s?.active ?? snapshot.liveOpenHumanTickets),
          color: ReviewHudColors.cyan,
        ),
        _StatLine(
          label: 'CSKH chưa phân công',
          value: formatAdminCount(s?.unassigned),
          color: ReviewHudColors.amber,
        ),
        _StatLine(
          label: 'Sự cố đang mở',
          value: formatAdminCount(r?.active),
          color: ReviewHudColors.red,
        ),
        _StatLine(
          label: 'FRT trung bình (phút)',
          value: snapshot.avgHumanFrtMin == null
              ? '—'
              : snapshot.avgHumanFrtMin!.toStringAsFixed(1),
          color: ReviewHudColors.emerald,
        ),
      ],
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 11.5,
              color: ReviewHudColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTextStyles.mono.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}
