import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_charts.dart';
import '../widgets/business_color_tile.dart';
import 'preview_data.dart';
import 'preview_details_table.dart';
import '../widgets/business_metric_row.dart';
import 'preview_period_data.dart';
import '../widgets/business_metric_icon.dart';

part 'preview_people_panel.dart';
part 'preview_orders_finance_panels.dart';
part 'preview_reports_panel.dart';

class PreviewDashboard extends StatefulWidget {
  const PreviewDashboard({
    super.key,
    required this.section,
    required this.period,
    required this.data,
    required this.changePeriod,
    this.initialPhase,
    this.initialCode,
    this.initialPerson,
    this.initialView,
    this.pending = false,
  });
  final BusinessSection section;
  final BusinessPeriod period;
  final PreviewData data;
  final ValueChanged<BusinessPeriod> changePeriod;
  final BusinessOrderPhase? initialPhase;
  final String? initialCode;
  final String? initialPerson, initialView;
  final bool pending;

  @override
  State<PreviewDashboard> createState() => _PreviewDashboardState();
}

class _PreviewDashboardState extends State<PreviewDashboard> {
  static const phases = {
    BusinessOrderPhase.delivered: BusinessVisual.aqua,
    BusinessOrderPhase.open: Color(0xff93aed1),
    BusinessOrderPhase.returns: Color(0xfff1bc60),
    BusinessOrderPhase.cancelled: Color(0xffdf9182),
  };
  late BusinessOrderPhase? _phase = widget.initialPhase;
  late bool _pending = widget.pending;
  late String? _person = PreviewData.people.contains(widget.initialPerson)
      ? widget.initialPerson
      : null;
  int? _bucket;
  late _FinanceMetric? _financeMetric = _FinanceMetric.values
      .asNameMap()[widget.initialView];
  bool _more = false;
  late String _findCode = widget.initialCode ?? '';
  final _details = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null ||
        widget.initialPerson != null ||
        widget.initialPhase != null ||
        widget.initialView != null ||
        widget.pending) {
      _showDetails();
    }
  }

  void _change(VoidCallback update) => setState(update);

  void _showDetails([VoidCallback? update]) {
    if (update != null) _change(update);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _details.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: .02,
        duration: MediaQuery.disableAnimationsOf(target)
            ? Duration.zero
            : const Duration(milliseconds: 240),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final range = widget.data.range(widget.period);
    final orders = widget.data.inRange(range);
    final buckets = previewBuckets(widget.data, range, widget.period);
    final activeRange =
        '${previewDate(range.start)}${range.start == range.end ? '' : ' – ${previewDate(range.end)}'}/${range.end.year}';
    final dashboard = switch (widget.section) {
      BusinessSection.people => _people(orders),
      BusinessSection.orders => _orders(orders, buckets),
      BusinessSection.finance => _finance(orders, buckets),
      BusinessSection.reports => _reports(orders, buckets),
    };
    return BusinessPageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.section.label,
                    style: const TextStyle(
                      color: BusinessVisual.ink,
                      fontSize: 34,
                      letterSpacing: -1,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    activeRange,
                    style: const TextStyle(color: BusinessVisual.muted),
                  ),
                ],
              ),
              BusinessPeriodMenu(
                period: widget.period,
                onSelect: widget.changePeriod,
              ),
            ],
          ),
          const SizedBox(height: 15),
          BusinessMetricRow(metrics: dashboard.metrics),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 850 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    dashboard.main,
                    const SizedBox(height: 12),
                    dashboard.aside,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: dashboard.main),
                  const SizedBox(width: 14),
                  Expanded(flex: 3, child: dashboard.aside),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          KeyedSubtree(key: _details, child: dashboard.table),
        ],
      ),
    );
  }

  List<PreviewOrder> _filterBucket(
    List<PreviewOrder> orders,
    List<PreviewBucket> buckets,
  ) => _bucket == null ? orders : buckets[_bucket!].rows;

  Widget _barCard({
    required String title,
    required String note,
    required String primary,
    required List<BusinessChartPoint> points,
    String? secondary,
    bool select = false,
    Widget? action,
  }) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 7,
          children: [
            BusinessChartTitle(title, note: note),
            ?action,
          ],
        ),
        const SizedBox(height: 12),
        BusinessBarChart(
          points: points,
          label: primary,
          secondaryLabel: secondary,
          selected: _bucket,
          onSelect: !select
              ? null
              : (index) => setState(() {
                  _bucket = index == _bucket ? null : index;
                  _more = false;
                }),
        ),
      ],
    ),
  );

  Widget _orderTable(
    String title,
    List<PreviewOrder> orders, {
    bool finance = false,
    String? titleFilter,
  }) => PreviewDetailsTable(
    title: titleFilter == null
        ? '$title · ${orders.length}'
        : '$title · $titleFilter',
    action: orders.length <= 5
        ? null
        : TextButton(
            onPressed: () => setState(() => _more = !_more),
            child: Text(_more ? 'Thu gọn' : 'Xem thêm'),
          ),
    headers: [
      'Mã vận đơn',
      'Người tạo',
      'Thời điểm',
      if (finance) ...['Chi phí', 'COD'] else 'Trạng thái',
    ],
    rows: [
      for (final order in orders.take(_more ? 24 : 5))
        (
          cells: [
            order.code,
            order.person,
            previewTime(order.time),
            if (finance) ...[
              businessCurrency(order.cost),
              businessCurrency(order.cod),
            ] else
              order.phase.label,
          ],
          open: () => showPreviewDetail(context, order.code, {
            'Người tạo': order.person,
            'Thời điểm': previewTime(order.time),
            'Trạng thái': order.phase.label,
            'Chi phí': businessCurrency(order.cost),
            'COD thực thu': businessCurrency(order.cod),
          }),
        ),
    ],
  );
}

typedef _Dashboard = ({
  List<BusinessMetricCardData> metrics,
  Widget main,
  Widget aside,
  Widget table,
});
