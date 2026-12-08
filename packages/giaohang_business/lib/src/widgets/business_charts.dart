import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class BusinessVisual {
  static const background = Color(0xfff8f7fc);
  static const accent = Color(0xff6544a6);
  static const tint = Color(0xfff2edff);
  static const tintActive = Color(0xffe8dfff);
  static const ink = Color(0xff282036);
  static const muted = Color(0xff60566d);
  static const line = Color(0xffe4dfed);
  static const aqua = Color(0xff56ae99);
  static const secondarySeries = Color(0xff70a79e);
}

String chartAmount(num amount) => amount >= 1000000
    ? '${(amount / 1000000).toStringAsFixed(amount % 1000000 == 0 ? 0 : 1).replaceAll('.', ',')} tr'
    : amount >= 1000
    ? '${(amount / 1000).round()}k'
    : '${amount.round()}';

class BusinessChartCard extends StatelessWidget {
  const BusinessChartCard({
    super.key,
    required this.child,
    this.tinted = false,
  });
  final Widget child;
  final bool tinted;

  @override
  Widget build(BuildContext context) => Material(
    color: tinted ? BusinessVisual.tint : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: BorderSide(color: BusinessVisual.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}

class BusinessChartTitle extends StatelessWidget {
  const BusinessChartTitle(this.title, {super.key, this.note});
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: BusinessVisual.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -.3,
        ),
      ),
      if (note case final String text)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            text,
            style: const TextStyle(color: BusinessVisual.muted),
          ),
        ),
    ],
  );
}

typedef BusinessChartPoint = ({String label, int primary, int secondary});
typedef BusinessChartSlice = ({String label, int value, Color color});

class BusinessBarChart extends StatelessWidget {
  const BusinessBarChart({
    super.key,
    required this.points,
    required this.label,
    this.secondaryLabel,
    this.formatValue = chartAmount,
    this.selected,
    this.onSelect,
  });
  final List<BusinessChartPoint> points;
  final String label;
  final String? secondaryLabel;
  final String Function(num) formatValue;
  final int? selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final peak = points.fold(
      1,
      (top, p) => math.max(top, math.max(p.primary, p.secondary)),
    );
    final rawStep = peak / 4;
    final scale = math.pow(10, (math.log(rawStep) / math.ln10).floor());
    final step = math.max(1, (rawStep / scale).ceil() * scale);
    final ceiling = math.max(4, step * 4);
    final textScaler = MediaQuery.textScalerOf(context);
    final double slotHeight = textScaler.scale(11) > 15 ? 44 : 29;
    final axisWidth = textScaler.scale(42).clamp(42.0, 80.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            _ChartLegend(label, BusinessVisual.accent),
            if (secondaryLabel case final String name)
              _ChartLegend(name, BusinessVisual.secondarySeries),
          ],
        ),
        const SizedBox(height: 13),
        SizedBox(
          height: 216 + slotHeight,
          child: Row(
            children: [
              ExcludeSemantics(
                child: SizedBox(
                  width: axisWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (var tick = 4; tick >= 0; tick--)
                              Text(
                                chartAmount((ceiling * tick / 4).round()),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: BusinessVisual.muted,
                                  fontSize: 10,
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: slotHeight),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      bottom: slotHeight,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var line = 0; line <= 4; line++)
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: BusinessVisual.line,
                            ),
                        ],
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (index, point) in points.indexed)
                          Expanded(
                            child: Tooltip(
                              message:
                                  '${point.label} · $label: ${formatValue(point.primary)}'
                                  '${secondaryLabel == null ? '' : ' · $secondaryLabel: ${formatValue(point.secondary)}'}',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: onSelect == null
                                    ? null
                                    : () => onSelect!(index),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Flexible(
                                            child: _Bar(
                                              point.primary / ceiling,
                                              selected == index
                                                  ? BusinessVisual.ink
                                                  : BusinessVisual.accent,
                                            ),
                                          ),
                                          if (secondaryLabel != null) ...[
                                            const SizedBox(width: 3),
                                            Flexible(
                                              child: _Bar(
                                                point.secondary / ceiling,
                                                BusinessVisual.secondarySeries,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    SizedBox(
                                      height: slotHeight,
                                      child: Center(
                                        child: Text(
                                          point.label,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: BusinessVisual.muted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.fraction, this.color);
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: FractionallySizedBox(
      heightFactor: fraction,
      child: Container(
        width: 31,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ),
    ),
  );
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, color: color, size: 9),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(color: BusinessVisual.muted, fontSize: 12),
        ),
      ),
    ],
  );
}

class BusinessDonut extends StatelessWidget {
  const BusinessDonut({
    super.key,
    required this.slices,
    required this.centerValue,
    required this.centerLabel,
    this.onSelect,
    this.selected,
    this.money = false,
  });
  final List<BusinessChartSlice> slices;
  final String centerValue, centerLabel;
  final ValueChanged<int>? onSelect;
  final int? selected;
  final bool money;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      LayoutBuilder(
        builder: (context, box) {
          final dimension = math.min(
            box.maxWidth,
            MediaQuery.textScalerOf(context).scale(152),
          );
          return SizedBox.square(
            dimension: dimension,
            child: CustomPaint(
              painter: _DonutPainter(slices),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        centerValue,
                        style: const TextStyle(
                          color: BusinessVisual.ink,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        centerLabel,
                        style: const TextStyle(
                          color: BusinessVisual.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 10),
      for (final (index, slice) in slices.indexed)
        InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: onSelect == null ? null : () => onSelect!(index),
          child: Ink(
            decoration: BoxDecoration(
              color: selected == index
                  ? BusinessVisual.tintActive
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 7),
            child: Row(
              children: [
                Icon(Icons.circle, color: slice.color, size: 9),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    slice.label,
                    style: const TextStyle(color: BusinessVisual.ink),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  money ? chartAmount(slice.value) : '${slice.value}',
                  style: const TextStyle(
                    color: BusinessVisual.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (onSelect != null)
                  const Icon(
                    Icons.chevron_right,
                    size: 17,
                    color: BusinessVisual.muted,
                  ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.slices);
  final List<BusinessChartSlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final area = (Offset.zero & size).deflate(12);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawOval(area, paint..color = BusinessVisual.tintActive);
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.value);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (final slice in slices) {
      final angle = slice.value / total * math.pi * 2;
      if (angle > .025) {
        canvas.drawArc(
          area,
          start + .0125,
          angle - .025,
          false,
          paint..color = slice.color,
        );
      }
      start += angle;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) => oldDelegate.slices != slices;
}
