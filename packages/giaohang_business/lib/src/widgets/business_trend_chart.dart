import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../business_format.dart';
import 'business_charts.dart';

class BusinessTrendChart extends StatelessWidget {
  const BusinessTrendChart({
    super.key,
    required this.points,
    required this.label,
    this.secondaryLabel,
  });

  final List<BusinessChartPoint> points;
  final String label;
  final String? secondaryLabel;

  @override
  Widget build(BuildContext context) {
    if (points.length < 4 ||
        points.every((point) => point.primary == 0 && point.secondary == 0)) {
      return BusinessBarChart(
        points: points,
        label: label,
        secondaryLabel: secondaryLabel,
      );
    }
    final peak = points.fold(
      1,
      (max, point) => math.max(max, math.max(point.primary, point.secondary)),
    );
    final step = math.pow(10, (math.log(peak) / math.ln10).floor());
    final ceiling = (peak / step).ceil() * step;
    final axisWidth = MediaQuery.textScalerOf(
      context,
    ).scale(48).clamp(48.0, 90.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: BusinessVisual.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (secondaryLabel case final other?)
              Text(
                other,
                style: const TextStyle(
                  color: Color(0xff18614f),
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(
              width: axisWidth,
              height: 192,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var tick = 4; tick >= 0; tick--)
                    Text(
                      chartAmount((ceiling * tick / 4).round()),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: BusinessVisual.muted,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SizedBox(
                height: 192,
                child: CustomPaint(
                  painter: _TrendPainter(
                    points,
                    ceiling,
                    secondaryLabel != null,
                  ),
                  child: Row(
                    children: [
                      for (final point in points)
                        Expanded(
                          child: Tooltip(
                            message:
                                '${point.label} · $label ${businessCurrency(point.primary)}'
                                '${secondaryLabel == null ? '' : ' · $secondaryLabel ${businessCurrency(point.secondary)}'}',
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: axisWidth, top: 4),
          child: Row(
            children: [
              for (final point in points)
                Expanded(
                  child: Text(
                    point.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      color: BusinessVisual.muted,
                    ),
                  ),
                ),
            ],
          ),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Số liệu theo mốc', style: TextStyle(fontSize: 13)),
          children: [
            for (final point in points)
              ListTile(
                dense: true,
                title: Text(point.label),
                subtitle: Text(
                  '$label · ${businessCurrency(point.primary)}'
                  '${secondaryLabel == null ? '' : '\n$secondaryLabel · ${businessCurrency(point.secondary)}'}',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.points, this.ceiling, this.showSecondary);

  final List<BusinessChartPoint> points;
  final num ceiling;
  final bool showSecondary;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - 7;
    const top = 7.0;
    final grid = Paint()..color = BusinessVisual.line;
    for (var tick = 0; tick <= 4; tick++) {
      final y = top + (bottom - top) * tick / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (showSecondary) {
      _line(
        canvas,
        size,
        top,
        bottom,
        (p) => p.secondary,
        const Color(0xff34816d),
        fill: false,
      );
    }
    _line(
      canvas,
      size,
      top,
      bottom,
      (p) => p.primary,
      BusinessVisual.accent,
      fill: true,
    );
  }

  void _line(
    Canvas canvas,
    Size size,
    double top,
    double bottom,
    int Function(BusinessChartPoint) value,
    Color color, {
    required bool fill,
  }) {
    final locations = [
      for (final (index, point) in points.indexed)
        Offset(
          size.width * (index + .5) / points.length,
          bottom - (bottom - top) * value(point) / ceiling,
        ),
    ];
    final path = Path()..moveTo(locations.first.dx, locations.first.dy);
    for (final p in locations.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (fill) {
      final area = Path.from(path)
        ..lineTo(locations.last.dx, bottom)
        ..lineTo(locations.first.dx, bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: .27),
              color.withValues(alpha: .025),
            ],
          ).createShader(Rect.fromLTWH(0, top, size.width, bottom - top)),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = fill ? 2.5 : 1.65
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (final point in locations) {
      canvas.drawCircle(point, fill ? 3 : 2.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      points != oldDelegate.points ||
      ceiling != oldDelegate.ceiling ||
      showSecondary != oldDelegate.showSecondary;
}
