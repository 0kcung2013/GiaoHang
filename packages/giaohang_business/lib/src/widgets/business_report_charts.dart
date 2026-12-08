import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';

import '../business_format.dart';
import '../data/business_analytics.dart';
import 'business_charts.dart';
import 'business_color_tile.dart';
import 'business_frame.dart';
import 'business_metric_icon.dart';
import 'business_metric_row.dart';
import 'business_section_charts.dart';

class BusinessReportCharts extends StatelessWidget {
  const BusinessReportCharts({super.key, required this.report});

  final BusinessReport report;

  @override
  Widget build(BuildContext context) {
    final from = VietnamTime.toWallClock(report.start);
    final until = VietnamTime.toWallClock(report.end);
    final range = DateTimeRange(
      start: VietnamTime.dateOnly(from),
      end: DateTime(until.year, until.month, until.day - 1),
    );
    final timeBuckets = businessTimeBuckets(range);
    final bucketDuration = timeBuckets.first.end.difference(
      timeBuckets.first.start,
    );
    final timeLabel = switch (bucketDuration.inHours) {
      < 24 => 'theo giờ',
      24 => 'theo ngày',
      _ => 'theo thời gian',
    };
    final buckets = [
      for (final bucket in timeBuckets)
        (
          label: _bucketLabel(bucket),
          totals: BusinessFinanceSnapshot(
            report.orders.where(
              (order) => inBusinessBucket(order.eventAt, bucket),
            ),
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessMetricRow(
          metrics: [
            businessMetric(
              BusinessReportStrings.shippingExpense,
              businessCurrency(report.senderCharges),
              BusinessGlyph.receipt,
              BusinessTilePalette.blue,
              null,
              note: 'Theo ngày đơn hoàn tất',
            ),
            businessMetric(
              BusinessReportStrings.collectedCodWithAcronym,
              businessCurrency(report.deliveredCod),
              BusinessGlyph.wallet,
              BusinessTilePalette.cyan,
              null,
            ),
            businessMetric(
              BusinessReportStrings.statementOrderCount,
              '${report.orders.length}',
              BusinessGlyph.report,
              BusinessTilePalette.violet,
              null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        BusinessChartPair(
          main: LayoutBuilder(
            builder: (context, box) {
              final charts = [
                _ReportMoneyChart(
                  title: 'Chi phí $timeLabel',
                  label: BusinessReportStrings.shippingExpense,
                  note: 'Chi phí sau hoàn phí · Đơn vị đồng',
                  points: [
                    for (final bucket in buckets)
                      (
                        label: bucket.label,
                        primary: bucket.totals.cost,
                        secondary: 0,
                      ),
                  ],
                ),
                _ReportMoneyChart(
                  title: '${BusinessReportStrings.collectedCod} $timeLabel',
                  label: BusinessReportStrings.collectedCod,
                  note: 'Từ đơn đã giao · Đơn vị đồng',
                  points: [
                    for (final bucket in buckets)
                      (
                        label: bucket.label,
                        primary: bucket.totals.cod,
                        secondary: 0,
                      ),
                  ],
                ),
              ];
              if (box.maxWidth < MediaQuery.textScalerOf(context).scale(680)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    charts.first,
                    const SizedBox(height: 12),
                    charts.last,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: charts.first),
                  const SizedBox(width: 12),
                  Expanded(child: charts.last),
                ],
              );
            },
          ),
          aside: _ReportOrderStatuses(orders: report.orders),
        ),
      ],
    );
  }

  String _bucketLabel(BusinessTimeBucket bucket) {
    final first = VietnamTime.toWallClock(bucket.start);
    final after = VietnamTime.toWallClock(bucket.end);
    if (bucket.end.difference(bucket.start).inHours < 24) {
      return '${first.hour}–${after.hour == 0 ? 24 : after.hour}h';
    }
    final last = after.subtract(const Duration(seconds: 1));
    if (first.day == last.day && first.month == last.month) {
      return '${first.day}/${first.month}';
    }
    if (first.month == last.month) {
      return '${first.day}–${last.day}/${last.month}';
    }
    return '${first.day}/${first.month}–${last.day}/${last.month}';
  }
}

class _ReportMoneyChart extends StatelessWidget {
  const _ReportMoneyChart({
    required this.title,
    required this.label,
    required this.note,
    required this.points,
  });

  final String title, label, note;
  final List<BusinessChartPoint> points;

  @override
  Widget build(BuildContext context) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessChartTitle(title, note: note),
        const SizedBox(height: 12),
        if (points.every((point) => point.primary == 0))
          const BusinessLoadNote(
            message: 'Chưa phát sinh trong khoảng đã chọn.',
          )
        else
          BusinessBarChart(
            label: label,
            points: points,
            formatValue: businessCurrency,
          ),
      ],
    ),
  );
}

class _ReportOrderStatuses extends StatelessWidget {
  const _ReportOrderStatuses({required this.orders});

  final List<BusinessReportOrder> orders;

  @override
  Widget build(BuildContext context) {
    const categories = [
      (status: 'delivered', label: 'Đã giao', color: Color(0xff44877c)),
      (status: 'returned', label: 'Đã hoàn hàng', color: Color(0xffd39b54)),
      (status: 'cancelled', label: 'Đã hủy', color: Color(0xffc37174)),
    ];
    final counts = <String, int>{};
    for (final order in orders) {
      counts.update(order.status, (count) => count + 1, ifAbsent: () => 1);
    }
    final other =
        orders.length -
        categories.fold<int>(
          0,
          (sum, item) => sum + (counts[item.status] ?? 0),
        );
    return BusinessChartCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BusinessChartTitle('Đơn theo trạng thái'),
          const SizedBox(height: 14),
          if (orders.isEmpty)
            const BusinessLoadNote(message: 'Chưa có đơn trong bảng kê.')
          else
            BusinessDonut(
              centerValue: '${orders.length}',
              centerLabel: 'đơn trong bảng kê',
              slices: [
                for (final category in categories)
                  (
                    label: category.label,
                    value: counts[category.status] ?? 0,
                    color: category.color,
                  ),
                if (other > 0)
                  (label: 'Khác', value: other, color: const Color(0xff8891a5)),
              ],
            ),
        ],
      ),
    );
  }
}
