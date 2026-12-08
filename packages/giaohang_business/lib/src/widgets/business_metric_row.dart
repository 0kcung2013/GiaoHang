import 'package:flutter/material.dart';

import 'business_charts.dart';
import 'business_color_tile.dart';
import 'business_metric_icon.dart';

typedef BusinessMetricCardData = ({
  String label,
  String value,
  String note,
  BusinessGlyph icon,
  BusinessTilePalette colors,
  bool selected,
  VoidCallback? open,
});

class BusinessMetricRow extends StatelessWidget {
  const BusinessMetricRow({
    super.key,
    required this.metrics,
    this.compact = false,
  });
  final List<BusinessMetricCardData> metrics;
  final bool compact;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
      final columns = largeText || box.maxWidth < (compact ? 300 : 460)
          ? 1
          : box.maxWidth >= 1000
          ? metrics.length
          : 2;
      final width = (box.maxWidth - (columns - 1) * 12) / columns;
      return Wrap(
        spacing: 12,
        runSpacing: 10,
        children: [
          for (final metric in metrics)
            SizedBox(
              width: width,
              child: _MetricCard(
                metric: metric,
                compact: compact,
                narrow: width < 200,
              ),
            ),
        ],
      );
    },
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.metric,
    required this.compact,
    required this.narrow,
  });
  final BusinessMetricCardData metric;
  final bool compact, narrow;

  @override
  Widget build(BuildContext context) => BusinessColorTile(
    colors: metric.colors,
    selected: metric.selected,
    open: metric.open,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: compact ? 75 : 106),
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metric.label,
                    style: TextStyle(
                      color: metric.colors.ink,
                      fontSize: compact ? 13 : 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .08,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    metric.value,
                    style: TextStyle(
                      color: BusinessVisual.ink,
                      fontSize: compact ? (narrow ? 19 : 24) : 28,
                      height: 1.07,
                      letterSpacing: -.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (metric.note.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      metric.note,
                      style: const TextStyle(
                        color: BusinessVisual.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!compact || !narrow) ...[
              const SizedBox(width: 10),
              BusinessMetricIcon(
                icon: metric.icon,
                size: compact
                    ? 41
                    : narrow
                    ? 48
                    : 59,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
