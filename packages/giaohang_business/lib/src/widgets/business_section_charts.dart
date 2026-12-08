import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_sections.dart';
import '../data/business_analytics.dart';
import 'business_charts.dart';
import 'business_color_tile.dart';
import 'business_frame.dart';
import 'business_metric_icon.dart';
import 'business_metric_row.dart';

BusinessMetricCardData businessMetric(
  String label,
  String value,
  BusinessGlyph icon,
  BusinessTilePalette colors,
  VoidCallback? open, {
  String note = '',
  bool selected = false,
}) => (
  label: label,
  value: value,
  note: note,
  icon: icon,
  colors: colors,
  selected: selected,
  open: open,
);

class BusinessChartPair extends StatelessWidget {
  const BusinessChartPair({super.key, required this.main, required this.aside});
  final Widget main, aside;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < 850 ||
          MediaQuery.textScalerOf(context).scale(14) > 20) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [main, const SizedBox(height: 12), aside],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 7, child: main),
          const SizedBox(width: 14),
          Expanded(flex: 3, child: aside),
        ],
      );
    },
  );
}

class BusinessChartLoad<T> extends StatelessWidget {
  const BusinessChartLoad({
    super.key,
    required this.future,
    required this.retry,
    required this.render,
  });
  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T) render;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (snapshot.hasError) {
        final tooLarge =
            snapshot.error is FormatException &&
            (snapshot.error as FormatException).message ==
                'BUSINESS_CHART_RANGE_TOO_LARGE';
        return BusinessSurface(
          child: BusinessLoadNote(
            message: tooLarge
                ? 'Có quá nhiều đơn. Chọn kỳ ngắn hơn để xem biểu đồ.'
                : BusinessText.unavailable,
            retry: tooLarge ? null : retry,
          ),
        );
      }
      return render(snapshot.requireData);
    },
  );
}

class BusinessOrdersCharts extends StatelessWidget {
  const BusinessOrdersCharts({
    super.key,
    required this.rows,
    required this.range,
    required this.selected,
    required this.select,
  });
  final List<BusinessOrderSample> rows;
  final DateTimeRange range;
  final BusinessOrderPhase? selected;
  final ValueChanged<BusinessOrderPhase?> select;

  static const _colors = {
    BusinessOrderPhase.delivered: BusinessVisual.aqua,
    BusinessOrderPhase.open: Color(0xff9d8dcb),
    BusinessOrderPhase.returns: Color(0xffd39b54),
    BusinessOrderPhase.cancelled: Color(0xffc37174),
    BusinessOrderPhase.other: Color(0xffabb2c1),
  };

  @override
  Widget build(BuildContext context) {
    final values = {
      for (final phase in _colors.keys)
        phase: rows.where((row) => row.phase == phase).length,
    };
    final shown = _colors.keys
        .where(
          (phase) => phase != BusinessOrderPhase.other || values[phase]! > 0,
        )
        .toList();
    final buckets = businessTimeBuckets(range);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessMetricRow(
          metrics: [
            businessMetric(
              'Đơn đã tạo',
              '${rows.length}',
              BusinessGlyph.parcel,
              BusinessTilePalette.blue,
              () => select(null),
              note: 'Trong kỳ',
              selected: selected == null,
            ),
            businessMetric(
              'Đã giao',
              '${values[BusinessOrderPhase.delivered]}',
              BusinessGlyph.delivered,
              BusinessTilePalette.green,
              () => select(BusinessOrderPhase.delivered),
              selected: selected == BusinessOrderPhase.delivered,
            ),
            businessMetric(
              'Hoàn hàng',
              '${values[BusinessOrderPhase.returns]}',
              BusinessGlyph.returnParcel,
              BusinessTilePalette.amber,
              () => select(BusinessOrderPhase.returns),
              selected: selected == BusinessOrderPhase.returns,
            ),
            businessMetric(
              'Đang xử lý',
              '${values[BusinessOrderPhase.open]}',
              BusinessGlyph.truck,
              BusinessTilePalette.violet,
              () => select(BusinessOrderPhase.open),
              selected: selected == BusinessOrderPhase.open,
            ),
          ],
        ),
        const SizedBox(height: 14),
        BusinessChartPair(
          main: BusinessChartCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BusinessChartTitle('Đơn tạo theo thời gian'),
                const SizedBox(height: 10),
                BusinessBarChart(
                  label: 'Số đơn',
                  points: [
                    for (final bucket in buckets)
                      (
                        label: bucket.label,
                        primary: rows
                            .where(
                              (row) => inBusinessBucket(row.createdAt, bucket),
                            )
                            .length,
                        secondary: 0,
                      ),
                  ],
                ),
              ],
            ),
          ),
          aside: BusinessChartCard(
            tinted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BusinessChartTitle('Tình trạng đơn'),
                const SizedBox(height: 10),
                BusinessDonut(
                  slices: [
                    for (final phase in shown)
                      (
                        label: phase.label,
                        value: values[phase]!,
                        color: _colors[phase]!,
                      ),
                  ],
                  centerValue: '${rows.length}',
                  centerLabel: 'đơn trong kỳ',
                  selected: selected == null ? null : shown.indexOf(selected!),
                  onSelect: (index) =>
                      select(shown[index] == selected ? null : shown[index]),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class BusinessMembersCharts extends StatelessWidget {
  const BusinessMembersCharts({
    super.key,
    required this.members,
    required this.ownerId,
    required this.rows,
    required this.viewMembers,
    required this.viewOrders,
    required this.viewCreator,
  });
  final List<BusinessMembership> members;
  final String? ownerId;
  final List<BusinessOrderSample> rows;
  final ValueChanged<bool> viewMembers;
  final VoidCallback viewOrders;
  final ValueChanged<String> viewCreator;

  @override
  Widget build(BuildContext context) {
    final active = members
        .where((member) => member.status == 'active')
        .toList();
    final pending = members
        .where((member) => member.status == 'pending')
        .length;
    final byCreator = <String, int>{};
    for (final row in rows) {
      final id = row.creatorId;
      if (id != null && id != ownerId) {
        byCreator.update(id, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final ranked = active.where((member) => member.memberId != null).toList()
      ..sort(
        (a, b) =>
            (byCreator[b.memberId] ?? 0).compareTo(byCreator[a.memberId] ?? 0),
      );
    final peak = math.max(
      1,
      ranked.isEmpty ? 0 : byCreator[ranked.first.memberId] ?? 0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessMetricRow(
          metrics: [
            businessMetric(
              'Đang hoạt động',
              '${active.length}',
              BusinessGlyph.team,
              BusinessTilePalette.blue,
              () => viewMembers(false),
            ),
            businessMetric(
              BusinessText.pendingInvites,
              '$pending',
              BusinessGlyph.invite,
              BusinessTilePalette.amber,
              () => viewMembers(true),
            ),
            businessMetric(
              'Đơn do nhân viên tạo',
              '${byCreator.values.fold<int>(0, (sum, value) => sum + value)}',
              BusinessGlyph.parcel,
              BusinessTilePalette.green,
              viewOrders,
              note: 'Trong kỳ',
            ),
          ],
        ),
        const SizedBox(height: 14),
        BusinessChartPair(
          main: BusinessChartCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BusinessChartTitle(
                  'Số đơn theo nhân viên đang hoạt động',
                  note: 'Tối đa 8 người theo số đơn trong kỳ',
                ),
                const SizedBox(height: 8),
                if (ranked.isEmpty)
                  const BusinessLoadNote(
                    message: 'Chưa có nhân viên đang hoạt động.',
                  ),
                for (final member in ranked.take(8))
                  InkWell(
                    onTap: () => viewCreator(member.memberId!),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Text(
                              member.email,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 5,
                            child: LinearProgressIndicator(
                              color: BusinessVisual.accent,
                              backgroundColor: BusinessVisual.tint,
                              value: (byCreator[member.memberId] ?? 0) / peak,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('${byCreator[member.memberId] ?? 0}'),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          aside: BusinessChartCard(
            tinted: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BusinessChartTitle('Thành viên & lời mời'),
                const SizedBox(height: 12),
                BusinessDonut(
                  slices: [
                    (
                      label: 'Đang hoạt động',
                      value: active.length,
                      color: BusinessVisual.aqua,
                    ),
                    (
                      label: 'Chờ chấp nhận',
                      value: pending,
                      color: const Color(0xffd39b54),
                    ),
                  ],
                  centerValue: '${active.length}',
                  centerLabel: 'nhân viên',
                  onSelect: (index) => viewMembers(index == 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
