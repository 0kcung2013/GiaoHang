import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_analytics.dart';
import '../data/business_repository.dart';
import '../widgets/business_campus_map.dart';
import '../widgets/business_color_tile.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_home_charts.dart';
import '../widgets/business_home_search.dart';
import '../widgets/business_metric_icon.dart';
import '../widgets/business_metric_row.dart';
import '../widgets/business_recent_orders.dart';

class BusinessOverviewScreen extends StatefulWidget {
  const BusinessOverviewScreen({
    super.key,
    required this.repository,
    required this.signOut,
    this.accountLocation,
  });
  final BusinessRepository repository;
  final Future<void> Function() signOut;
  final String? accountLocation;

  @override
  State<BusinessOverviewScreen> createState() => _BusinessOverviewScreenState();
}

typedef _Overview = (
  BusinessOrderCounts?,
  BusinessMoney?,
  BusinessMoney?,
  BusinessWorkspace?,
  BusinessPage?,
);

class _BusinessOverviewScreenState extends State<BusinessOverviewScreen> {
  BusinessPeriod _period = BusinessPeriod.today;
  late Future<_Overview> _overview = _fetch();

  Future<_Overview> _fetch() {
    final repository = widget.repository;
    final range = _period.range();
    return (
      _read(() => repository.orderCounts(range)),
      _read(() => repository.money(range)),
      _read(() => repository.money(businessPreviousRange(range))),
      _read(repository.workspace),
      _read(() => repository.activity(BusinessActivity.orders, range)),
    ).wait;
  }

  Future<T?> _read<T>(Future<T> Function() request) async {
    try {
      return await request();
    } catch (_) {
      return null;
    }
  }

  void _reload([BusinessPeriod? period]) => setState(() {
    _period = period ?? _period;
    _overview = _fetch();
  });

  void _open(
    BusinessSection section, [
    Map<String, String> filters = const {},
  ]) {
    if (filters['order'] case final String id
        when section == BusinessSection.orders) {
      context.push('${section.path}/$id');
      return;
    }
    context.go(section.location({'period': _period.name, ...filters}));
  }

  BusinessSearchResult _searchOrder(BusinessRow row) => (
    title: businessOrderTitle(row),
    note: [
      if (businessOrderIsPersonal(row)) BusinessText.personalOrder,
      businessValue(row['creator_name']),
      businessOrderStatus(row['status']),
      businessWhen(row['created_at']),
    ].where((part) => part != '—').join(' · '),
    terms: businessValue(row['creator_name']),
    section: BusinessSection.orders,
    filters: {'order': row['id'] as String},
  );

  Future<List<BusinessSearchResult>> _findOrders(String tracking) async {
    final page = await widget.repository.orders(null, tracking: tracking);
    return page.rows.take(8).map(_searchOrder).toList();
  }

  List<BusinessSearchResult> _candidates(
    BusinessWorkspace? workspace,
    List<BusinessRow> recent,
  ) => [
    for (final member in workspace?.members ?? const <BusinessMembership>[])
      (
        title: member.email,
        note: member.status == 'pending'
            ? BusinessText.pendingInvites
            : 'Thành viên doanh nghiệp',
        terms: {
          if (member.memberName case final name?) name,
          for (final row in recent)
            if (member.memberId != null &&
                row['created_by_user_id'] == member.memberId)
              businessValue(row['creator_name']),
        }.join(' '),
        section: BusinessSection.people,
        filters: {'tab': member.status, 'member': member.id},
      ),
    for (final row in recent.take(12)) _searchOrder(row),
  ];

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _overview,
    builder: (context, snapshot) {
      final ready = snapshot.connectionState == ConnectionState.done;
      final (counts, money, previous, workspace, activity) = ready
          ? snapshot.data ?? (null, null, null, null, null)
          : (null, null, null, null, null);
      final partial =
          ready &&
          [counts, money, previous, workspace, activity].contains(null);
      return BusinessFrame(
        signOut: widget.signOut,
        customerAccountLocation: widget.accountLocation,
        period: _period,
        toolbar: BusinessHomeSearch(
          period: _period,
          pickPeriod: _reload,
          open: _open,
          candidates: _candidates(workspace, activity?.rows ?? []),
          findOrders: _findOrders,
          inHeader: true,
        ),
        child: BusinessPageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BusinessCampusMap(open: _open),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  BusinessPeriodMenu(period: _period, onSelect: _reload),
                  IconButton.outlined(
                    tooltip: BusinessText.refresh,
                    onPressed: ready ? _reload : null,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              if (!ready) const LinearProgressIndicator(),
              const SizedBox(height: 10),
              _metrics(counts, money, workspace),
              if (partial)
                BusinessLoadNote(
                  message: 'Một số chỉ số chưa tải được.',
                  retry: _reload,
                ),
              const SizedBox(height: 16),
              BusinessHomeCharts(
                counts: counts,
                money: money,
                previous: previous,
                workspace: workspace,
                open: _open,
              ),
              if (ready) ...[
                const SizedBox(height: 12),
                BusinessRecentOrders(
                  rows: activity?.rows,
                  openOrder: (id) =>
                      _open(BusinessSection.orders, {'order': id}),
                  openOrders: () => _open(BusinessSection.orders),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget _metrics(
    BusinessOrderCounts? counts,
    BusinessMoney? money,
    BusinessWorkspace? workspace,
  ) => BusinessMetricRow(
    compact: true,
    metrics: [
      (
        label: _period == BusinessPeriod.today
            ? 'Đơn tạo hôm nay'
            : 'Đơn tạo trong kỳ',
        value: businessValue(counts?.total),
        note: '',
        icon: BusinessGlyph.parcel,
        colors: BusinessTilePalette.blue,
        selected: false,
        open: () => _open(BusinessSection.orders),
      ),
      (
        label: BusinessText.serviceCost,
        value: businessCurrency(money?.cost),
        note: '',
        icon: BusinessGlyph.receipt,
        colors: BusinessTilePalette.amber,
        selected: false,
        open: () => _open(BusinessSection.finance, {'view': 'cost'}),
      ),
      (
        label: BusinessText.cod,
        value: businessCurrency(money?.cod),
        note: '',
        icon: BusinessGlyph.wallet,
        colors: BusinessTilePalette.cyan,
        selected: false,
        open: () => _open(BusinessSection.finance, {'view': 'cod'}),
      ),
      (
        label: BusinessText.activeMembers,
        value: businessValue(
          workspace?.members
              .where((member) => member.status == 'active')
              .length,
        ),
        note: '',
        icon: BusinessGlyph.team,
        colors: BusinessTilePalette.violet,
        selected: false,
        open: () => _open(BusinessSection.people),
      ),
    ],
  );
}
