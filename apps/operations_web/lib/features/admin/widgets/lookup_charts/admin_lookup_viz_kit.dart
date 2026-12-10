import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';

/// Dữ liệu 1 thẻ KPI gọn (ít chữ) cho các trang Tra cứu vận hành.
class LookupKpiItem {
  const LookupKpiItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.badge,
    this.selected = false,
    this.onTap,
    this.key,
  });

  final Key? key;
  final String label, value;
  final String? badge;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback? onTap;
}

/// Dải 4 thẻ KPI tối giản dùng chung cho cả 5 trang Tra cứu vận hành.
class LookupKpiStrip extends StatelessWidget {
  const LookupKpiStrip({required this.items, super.key});
  final List<LookupKpiItem> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final cols = constraints.maxWidth >= 700 && scale <= 1.3
          ? items.length.clamp(1, 4)
          : constraints.maxWidth >= 420
          ? 2
          : 1;
      const gap = 10.0;
      final width = (constraints.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final item in items)
            SizedBox(
              width: width,
              child: _LookupKpiCard(item: item),
            ),
        ],
      );
    },
  );
}

class _LookupKpiCard extends StatelessWidget {
  const _LookupKpiCard({required this.item});
  final LookupKpiItem item;

  @override
  Widget build(BuildContext context) {
    final c = item.accent;
    return Material(
      color: item.selected
          ? c.withValues(alpha: 0.12)
          : const Color(0xEB071428),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: item.key,
        onTap: item.onTap,
        hoverColor: c.withValues(alpha: 0.08),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: item.selected
                  ? c.withValues(alpha: 0.85)
                  : ReviewHudColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [c, c.withValues(alpha: 0.12)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                    color: ReviewHudColors.textMuted,
                                  ),
                                ),
                              ),
                              if (item.badge != null) ...[
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.badge!,
                                    style: AppTextStyles.mono.copyWith(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: c,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item.value,
                              maxLines: 1,
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                height: 1.08,
                                color:
                                    c == ReviewHudColors.red &&
                                        item.value != '0' &&
                                        item.value != '—'
                                    ? ReviewHudColors.red
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: c.withValues(alpha: 0.35)),
                      ),
                      child: Icon(item.icon, size: 16, color: c),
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
}

/// Khung chứa biểu đồ tối giản (nhẹ GPU, không BoxShadow blur, bọc RepaintBoundary).
class LookupChartCard extends StatelessWidget {
  const LookupChartCard({
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(14),
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xEB071428),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ReviewHudColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );
}

/// Biểu đồ kết hợp Cột gradient phát sáng (cột đỉnh vàng kim) + Đường xu hướng mượt.
class LookupComboBarLineChart extends StatelessWidget {
  const LookupComboBarLineChart({
    required this.labels,
    required this.barValues,
    required this.lineValues,
    this.height = 152,
    this.lineColor = ReviewHudColors.emerald,
    this.emptyText = 'Chưa có dữ liệu',
    super.key,
  });

  final List<String> labels;
  final List<double> barValues;
  final List<double> lineValues;
  final double height;
  final Color lineColor;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final hasAny = barValues.any((v) => v > 0) || lineValues.any((v) => v > 0);
    if (!hasAny || labels.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            emptyText,
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
          ),
        ),
      );
    }
    var peakIdx = 0;
    for (var i = 1; i < barValues.length; i++) {
      if (barValues[i] > barValues[peakIdx]) peakIdx = i;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _ComboPainter(
              bars: barValues,
              line: lineValues,
              peakIndex: peakIdx,
              lineColor: lineColor,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9,
                    fontWeight: i == peakIdx
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: i == peakIdx
                        ? const Color(0xFFFFD166)
                        : ReviewHudColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ComboPainter extends CustomPainter {
  const _ComboPainter({
    required this.bars,
    required this.line,
    required this.peakIndex,
    required this.lineColor,
  });

  final List<double> bars, line;
  final int peakIndex;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 26.0;
    const topPad = 12.0;
    final chartW = math.max(20.0, size.width - leftPad - 4);
    final chartH = math.max(20.0, size.height - topPad - 4);
    final maxBar = bars.fold<double>(0, math.max);
    final maxLine = line.fold<double>(0, math.max);
    final peak = math.max(1.0, math.max(maxBar, maxLine) * 1.12);

    final gridPaint = Paint()
      ..color = const Color(0x1E00D4FF)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartH * (i / 3);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final v = ((1 - i / 3) * peak).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$v',
          style: const TextStyle(
            fontSize: 8.5,
            color: ReviewHudColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final n = bars.length;
    final slotW = chartW / math.max(1, n);
    final barW = (slotW * 0.42).clamp(6.0, 18.0);
    final pts = <Offset>[];

    for (var i = 0; i < n; i++) {
      final cx = leftPad + i * slotW + slotW / 2;
      final bh = (bars[i] / peak) * (chartH - 4);
      if (bh > 1) {
        final isPeak = i == peakIndex;
        final rect = Rect.fromLTWH(
          cx - barW / 2,
          topPad + chartH - bh,
          barW,
          bh,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isPeak
                  ? const [
                      Color(0xF0FFD166),
                      Color(0x80F59E0B),
                      Color(0x0CF59E0B),
                    ]
                  : const [
                      Color(0xDB00E5FF),
                      Color(0x5200B4D8),
                      Color(0x0A0077B6),
                    ],
            ).createShader(rect),
        );
      }
      final lv = i < line.length ? line[i] : 0.0;
      final ly = topPad + chartH - (lv / peak) * (chartH - 4);
      pts.add(Offset(cx, ly));
    }

    if (pts.length > 1) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i], p1 = pts[i + 1];
        final mx = (p0.dx + p1.dx) / 2;
        path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9,
      );
      for (final pt in pts) {
        canvas.drawCircle(pt, 3.0, Paint()..color = const Color(0xFF041122));
        canvas.drawCircle(
          pt,
          3.0,
          Paint()
            ..color = lineColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ComboPainter old) =>
      old.bars != bars ||
      old.line != line ||
      old.peakIndex != peakIndex ||
      old.lineColor != lineColor;
}

/// Phân đoạn dữ liệu cho Donut Chart.
class LookupDonutSegment {
  const LookupDonutSegment({
    required this.label,
    required this.count,
    required this.color,
    this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final VoidCallback? onTap;
}

/// Biểu đồ Donut nhiều phân đoạn sắc nét + chú giải tương tác bên phải.
class LookupDonutChart extends StatelessWidget {
  const LookupDonutChart({
    required this.segments,
    required this.centerValue,
    required this.centerLabel,
    this.size = 128,
    this.valueFormatter,
    super.key,
  });

  final List<LookupDonutSegment> segments;
  final String centerValue, centerLabel;
  final double size;
  final String Function(int)? valueFormatter;

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<int>(0, (s, e) => s + e.count);
    final donut = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutPainter(segments: segments, total: total),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    centerValue,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                ),
                Text(
                  centerLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 9.5,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final seg in segments)
          InkWell(
            onTap: seg.onTap,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 4),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: seg.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      seg.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 11,
                        color: ReviewHudColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${valueFormatter?.call(seg.count) ?? seg.count}'
                      '${total > 0 ? ' (${((seg.count / total) * 100).round()}%)' : ''}',
                      textAlign: TextAlign.end,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: seg.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 250) {
          return Column(children: [donut, const SizedBox(height: 10), legend]);
        }
        return Row(
          children: [
            donut,
            const SizedBox(width: 14),
            Expanded(child: legend),
          ],
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.segments, required this.total});
  final List<LookupDonutSegment> segments;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: r);
    const stroke = 11.5;

    if (total <= 0) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = const Color(0xFF0E2340)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      return;
    }

    var start = -math.pi / 2;
    const gap = 0.045;
    for (final seg in segments) {
      if (seg.count <= 0) continue;
      final sweep = (seg.count / total) * math.pi * 2;
      final drawSweep = math.max(0.05, sweep - gap);
      canvas.drawArc(
        rect,
        start + gap / 2,
        drawSweep,
        false,
        Paint()
          ..color = seg.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.segments != segments || old.total != total;
}

/// Biểu đồ thanh ngang phân bổ (cho 1★/2★/3★ hoặc top nhóm).
class LookupHorizontalBars extends StatelessWidget {
  const LookupHorizontalBars({required this.items, super.key});
  final List<LookupDonutSegment> items;

  @override
  Widget build(BuildContext context) {
    final total = items.fold<int>(0, (s, e) => s + e.count);
    final peak = items.fold<int>(1, (m, e) => math.max(m, e.count));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          InkWell(
            onTap: items[i].onTap,
            borderRadius: BorderRadius.circular(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 11.5,
                          letterSpacing: 0,
                          color: items[i].color,
                        ),
                      ),
                    ),
                    Text(
                      '${items[i].count}${total > 0 ? ' (${((items[i].count / total) * 100).round()}%)' : ''}',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.text,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    height: 7,
                    color: const Color(0xFF0A1D36),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: items[i].count <= 0
                          ? 0.0
                          : (items[i].count / peak).clamp(0.06, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              items[i].color.withValues(alpha: 0.65),
                              items[i].color,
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
  }
}

/// Biểu đồ cột nhóm 3 màu bo đỉnh (cho Sự cố theo nhóm).
class LookupGroupedBarChart extends StatelessWidget {
  const LookupGroupedBarChart({
    required this.groups,
    required this.colors,
    this.height = 148,
    super.key,
  });

  final List<({String label, List<int> values})> groups;
  final List<Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    final hasAny = groups.any((g) => g.values.any((v) => v > 0));
    if (!hasAny || groups.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Chưa có dữ liệu',
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _LookupGroupedBarPainter(groups: groups, colors: colors),
          ),
        ),
        const SizedBox(height: 6),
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
                    fontSize: 9.5,
                    color: ReviewHudColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _LookupGroupedBarPainter extends CustomPainter {
  const _LookupGroupedBarPainter({required this.groups, required this.colors});
  final List<({String label, List<int> values})> groups;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 24.0;
    const topPad = 10.0;
    final chartW = math.max(20.0, size.width - leftPad - 4);
    final chartH = math.max(20.0, size.height - topPad - 4);
    var peak = 1;
    for (final g in groups) {
      for (final v in g.values) {
        if (v > peak) peak = v;
      }
    }

    final grid = Paint()
      ..color = const Color(0x1C00D4FF)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + chartH * (i / 3);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), grid);
    }

    final slotW = chartW / groups.length;
    for (var i = 0; i < groups.length; i++) {
      final vals = groups[i].values;
      final barW = (slotW * 0.2).clamp(5.0, 12.0);
      const gap = 3.0;
      final totalW = vals.length * barW + (vals.length - 1) * gap;
      final startX = leftPad + i * slotW + slotW / 2 - totalW / 2;
      for (var k = 0; k < vals.length; k++) {
        final v = vals[k];
        if (v <= 0) continue;
        final h = math.max(5.0, (v / peak) * (chartH - 4));
        final rect = Rect.fromLTWH(
          startX + k * (barW + gap),
          topPad + chartH - h,
          barW,
          h,
        );
        final c = colors[k % colors.length];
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
              colors: [c, c.withValues(alpha: 0.35)],
            ).createShader(rect),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LookupGroupedBarPainter old) =>
      old.groups != groups || old.colors != colors;
}

/// Đồng hồ vòng cung tròn phát sáng dùng cho SLA / Tỷ lệ xác minh / Đối soát.
class LookupRadialGauge extends StatelessWidget {
  const LookupRadialGauge({
    required this.ratio,
    required this.centerText,
    required this.caption,
    required this.color,
    this.subText,
    this.size = 96,
    super.key,
  });

  final double ratio;
  final String centerText, caption;
  final String? subText;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _RadialRingPainter(ratio: ratio, color: color),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  centerText,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 8.5,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      if (subText != null) ...[
        const SizedBox(height: 6),
        Text(
          subText!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.mono.copyWith(
            fontSize: 10.5,
            color: ReviewHudColors.textSecondary,
          ),
        ),
      ],
    ],
  );
}

class _RadialRingPainter extends CustomPainter {
  const _RadialRingPainter({required this.ratio, required this.color});
  final double ratio;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFF0C223F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5,
    );
    final clamped = ratio.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * clamped,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadialRingPainter old) =>
      old.ratio != ratio || old.color != color;
}

/// Biểu đồ sóng diện tích Cyan mượt kèm vùng cảnh báo mất tín hiệu (cho Hành trình GPS).
class LookupAreaWaveChart extends StatelessWidget {
  const LookupAreaWaveChart({
    required this.values,
    required this.labels,
    this.gapIndices = const {},
    this.height = 112,
    this.emptyText = 'Chọn hành trình để xem biểu đồ vận tốc GPS',
    super.key,
  });

  final List<double> values;
  final List<String> labels;
  final Set<int> gapIndices;
  final double height;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            emptyText,
            style: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _WaveTelemetryPainter(
              values: values,
              gapIndices: gapIndices,
            ),
          ),
        ),
        if (labels.isNotEmpty) ...[
          const SizedBox(height: 4),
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
    );
  }
}

class _WaveTelemetryPainter extends CustomPainter {
  const _WaveTelemetryPainter({required this.values, required this.gapIndices});
  final List<double> values;
  final Set<int> gapIndices;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 26.0;
    const topPad = 8.0;
    final chartW = math.max(20.0, size.width - leftPad - 4);
    final chartH = math.max(20.0, size.height - topPad - 4);
    final peak = math.max(10.0, values.fold<double>(0, math.max) * 1.15);

    final grid = Paint()
      ..color = const Color(0x1C00D4FF)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 2; i++) {
      final y = topPad + chartH * (i / 2);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), grid);
      final v = ((1 - i / 2) * peak).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$v',
          style: const TextStyle(
            fontSize: 8.5,
            color: ReviewHudColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = leftPad + (i / (values.length - 1)) * chartW;
      final y = topPad + chartH * (1 - (values[i] / peak).clamp(0.0, 1.0));
      pts.add(Offset(x, y));
    }

    // Tô nền cảnh báo tại các đoạn khoảng cách thời gian dài (mất tín hiệu)
    for (final idx in gapIndices) {
      if (idx > 0 && idx < pts.length) {
        canvas.drawRect(
          Rect.fromLTRB(pts[idx - 1].dx, topPad, pts[idx].dx, topPad + chartH),
          Paint()..color = ReviewHudColors.amber.withValues(alpha: 0.14),
        );
      }
    }

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i], p1 = pts[i + 1];
      final mx = (p0.dx + p1.dx) / 2;
      line.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
    }
    final area = Path.from(line)
      ..lineTo(pts.last.dx, topPad + chartH)
      ..lineTo(pts.first.dx, topPad + chartH)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ReviewHudColors.cyan.withValues(alpha: 0.34),
            ReviewHudColors.cyan.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = ReviewHudColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _WaveTelemetryPainter old) =>
      old.values != values || old.gapIndices != gapIndices;
}

/// Thanh phân trang thống nhất cho các bảng Tra cứu vận hành.
class LookupPaginationBar extends StatelessWidget {
  const LookupPaginationBar({
    required this.summary,
    required this.previousLabel,
    required this.nextLabel,
    required this.canPrevious,
    required this.canNext,
    required this.onPrevious,
    required this.onNext,
    this.pageText,
    super.key,
  });

  final String summary, previousLabel, nextLabel;
  final String? pageText;
  final bool canPrevious, canNext;
  final VoidCallback onPrevious, onNext;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Wrap(
      spacing: 10,
      runSpacing: 6,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          summary,
          style: AppTextStyles.mono.copyWith(
            fontSize: 10.5,
            color: ReviewHudColors.textMuted,
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton(
              onPressed: canPrevious ? onPrevious : null,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                previousLabel,
                style: const TextStyle(fontSize: 11.5),
              ),
            ),
            if (pageText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ReviewHudColors.cyan.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: ReviewHudColors.cyan.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  pageText!,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: ReviewHudColors.cyan,
                  ),
                ),
              ),
            OutlinedButton(
              onPressed: canNext ? onNext : null,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(nextLabel, style: const TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
      ],
    ),
  );
}
