import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_campus_map.dart';
import '../widgets/business_color_tile.dart';
import 'preview_data.dart';
import '../widgets/business_home_charts.dart';
import '../widgets/business_home_search.dart';
import '../widgets/business_metric_row.dart';
import 'preview_period_data.dart';
import '../widgets/business_metric_icon.dart';

class PreviewCampusHome extends StatefulWidget {
  const PreviewCampusHome({super.key, required this.data});

  final PreviewData data;

  @override
  State<PreviewCampusHome> createState() => _PreviewCampusHomeState();
}

class _PreviewCampusHomeState extends State<PreviewCampusHome> {
  BusinessPeriod _period = BusinessPeriod.today;

  void _open(
    BusinessSection section, [
    Map<String, String> filters = const {},
  ]) => context.go(section.location({'period': _period.name, ...filters}));

  @override
  Widget build(BuildContext context) {
    final range = widget.data.range(_period);
    final orders = widget.data.inRange(range);
    final previous = previewBuckets(
      widget.data,
      range,
      _period,
    ).expand((bucket) => bucket.previous);
    return BusinessPageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BusinessHomeSearch(
            period: _period,
            pickPeriod: (period) => setState(() => _period = period),
            open: _open,
            candidates: [
              for (final person in PreviewData.people)
                (
                  title: person,
                  note: 'Nhân viên',
                  terms: '',
                  section: BusinessSection.people,
                  filters: {'person': person},
                ),
              for (final order in orders)
                (
                  title: order.code,
                  note: order.person,
                  terms: '',
                  section: BusinessSection.orders,
                  filters: {'order': order.code},
                ),
            ],
          ),
          const SizedBox(height: 14),
          _metrics(orders),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BusinessCampusMap(open: _open),
          ),
          const SizedBox(height: 16),
          BusinessHomeCharts(
            counts: (
              total: orders.length,
              byPhase: {
                for (final phase in BusinessOrderPhase.values)
                  phase: orders.where((order) => order.phase == phase).length,
              },
            ),
            money: (
              cost: PreviewData.cost(orders),
              cod: PreviewData.cod(orders),
            ),
            previous: (
              cost: PreviewData.cost(previous),
              cod: PreviewData.cod(previous),
            ),
            workspace: BusinessWorkspace(
              members: [
                for (final person in PreviewData.people)
                  BusinessMembership(
                    id: person,
                    email: person,
                    status: 'active',
                  ),
                for (final email in PreviewData.pendingEmails)
                  BusinessMembership(
                    id: email,
                    email: email,
                    status: 'pending',
                  ),
              ],
            ),
            open: _open,
          ),
        ],
      ),
    );
  }

  Widget _metrics(List<PreviewOrder> orders) => BusinessMetricRow(
    compact: true,
    metrics: [
      (
        label: _period == BusinessPeriod.today
            ? 'Đơn tạo hôm nay'
            : 'Đơn tạo trong kỳ',
        value: '${orders.length}',
        note: '',
        icon: BusinessGlyph.parcel,
        colors: BusinessTilePalette.blue,
        selected: false,
        open: () => _open(BusinessSection.orders),
      ),
      (
        label: BusinessText.serviceCost,
        value: businessCurrency(PreviewData.cost(orders)),
        note: '',
        icon: BusinessGlyph.receipt,
        colors: BusinessTilePalette.amber,
        selected: false,
        open: () => _open(BusinessSection.finance),
      ),
      (
        label: BusinessText.cod,
        value: businessCurrency(PreviewData.cod(orders)),
        note: '',
        icon: BusinessGlyph.wallet,
        colors: BusinessTilePalette.cyan,
        selected: false,
        open: () => _open(BusinessSection.finance),
      ),
      (
        label: BusinessText.activeMembers,
        value: '${PreviewData.people.length}',
        note: '',
        icon: BusinessGlyph.team,
        colors: BusinessTilePalette.violet,
        selected: false,
        open: () => _open(BusinessSection.people),
      ),
    ],
  );
}
