import 'package:flutter/material.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_analytics.dart';
import 'business_charts.dart';
import 'business_color_tile.dart';
import 'business_metric_icon.dart';
import 'business_metric_row.dart';
import 'business_section_charts.dart';
import 'business_trend_chart.dart';

enum BusinessFinanceView { cost, cod, returns }

class BusinessFinanceCharts extends StatelessWidget {
  const BusinessFinanceCharts({
    super.key,
    required this.snapshot,
    required this.range,
    required this.focus,
    required this.select,
  });
  final BusinessFinanceSnapshot snapshot;
  final DateTimeRange range;
  final BusinessFinanceView? focus;
  final ValueChanged<BusinessFinanceView?> select;

  @override
  Widget build(BuildContext context) {
    final buckets = businessTimeBuckets(range);
    final primary = switch (focus) {
      BusinessFinanceView.cod => BusinessText.cod,
      BusinessFinanceView.returns => 'Chi phí đơn hoàn',
      _ => 'Chi phí',
    };
    final points = [for (final bucket in buckets) _point(bucket)];
    const amber = Color(0xffd39b54);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessMetricRow(
          metrics: [
            businessMetric(
              BusinessText.serviceCost,
              businessCurrency(snapshot.cost),
              BusinessGlyph.receipt,
              BusinessTilePalette.blue,
              () => select(
                focus == BusinessFinanceView.cost
                    ? null
                    : BusinessFinanceView.cost,
              ),
              selected: focus == BusinessFinanceView.cost,
              note: 'Dịch vụ hoàn tất trong kỳ',
            ),
            businessMetric(
              BusinessText.cod,
              businessCurrency(snapshot.cod),
              BusinessGlyph.wallet,
              BusinessTilePalette.cyan,
              () => select(
                focus == BusinessFinanceView.cod
                    ? null
                    : BusinessFinanceView.cod,
              ),
              selected: focus == BusinessFinanceView.cod,
              note: 'Đơn đã giao',
            ),
            businessMetric(
              'Chi phí đơn hoàn',
              businessCurrency(snapshot.returnCost),
              BusinessGlyph.returnParcel,
              BusinessTilePalette.amber,
              () => select(
                focus == BusinessFinanceView.returns
                    ? null
                    : BusinessFinanceView.returns,
              ),
              selected: focus == BusinessFinanceView.returns,
              note: 'Đã nằm trong tổng chi phí',
            ),
          ],
        ),
        const SizedBox(height: 14),
        BusinessChartPair(
          main: BusinessChartCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BusinessChartTitle(
                  focus == null
                      ? 'Chi phí và COD theo thời gian'
                      : '$primary theo thời gian',
                  note: 'Theo mốc hoàn tất dịch vụ, đơn vị đồng',
                ),
                const SizedBox(height: 12),
                BusinessTrendChart(
                  points: points,
                  label: primary,
                  secondaryLabel: focus == null ? BusinessText.cod : null,
                ),
              ],
            ),
          ),
          aside: BusinessChartCard(
            tinted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BusinessChartTitle('Cơ cấu chi phí'),
                const SizedBox(height: 12),
                BusinessDonut(
                  slices: [
                    (
                      label: 'Đơn đã giao',
                      value: snapshot.cost - snapshot.returnCost,
                      color: BusinessVisual.aqua,
                    ),
                    (
                      label: 'Đơn hoàn hàng',
                      value: snapshot.returnCost,
                      color: amber,
                    ),
                  ],
                  centerValue: chartAmount(snapshot.cost),
                  centerLabel: 'đồng',
                  money: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  BusinessChartPoint _point(BusinessTimeBucket bucket) {
    final data = BusinessFinanceSnapshot(
      snapshot.orders.where((order) => inBusinessBucket(order.eventAt, bucket)),
    );
    return (
      label: bucket.label,
      primary: switch (focus) {
        BusinessFinanceView.cod => data.cod,
        BusinessFinanceView.returns => data.returnCost,
        _ => data.cost,
      },
      secondary: focus == null ? data.cod : 0,
    );
  }
}
