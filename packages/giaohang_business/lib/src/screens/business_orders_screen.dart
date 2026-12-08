import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import '../data/business_analytics.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_order_filters.dart';
import '../widgets/business_record_list.dart';
import '../widgets/business_section_charts.dart';

class BusinessOrdersScreen extends StatefulWidget {
  const BusinessOrdersScreen({
    super.key,
    required this.repository,
    required this.period,
    this.phase,
    this.actor,
  });

  final BusinessRepository repository;
  final BusinessPeriod period;
  final BusinessOrderPhase? phase;
  final String? actor;

  @override
  State<BusinessOrdersScreen> createState() => _BusinessOrdersScreenState();
}

class _BusinessOrdersScreenState extends State<BusinessOrdersScreen> {
  late final TextEditingController _search;
  late Future<BusinessWorkspace> _members;
  late DateTimeRange _range;
  late BusinessOrderPhase? _phase;
  late String? _actor;
  String _keyword = '';
  Timer? _searchDebounce;
  BusinessOrderSearchBy _searchBy = BusinessOrderSearchBy.tracking;
  int _revision = 0;
  DateTime? _attentionAt;
  late Future<List<BusinessOrderSample>> _chart;
  final _records = GlobalKey();

  @override
  void initState() {
    super.initState();
    _search = TextEditingController();
    _members = widget.repository.workspace();
    _phase = widget.phase;
    _actor = widget.actor;
    _range = widget.period.range();
    _chart = widget.repository.orderSamples(_range);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchFor(String text, {bool submit = false}) {
    _searchDebounce?.cancel();
    final keyword = switch (_searchBy) {
      BusinessOrderSearchBy.tracking => businessTrackingSearch(text),
      BusinessOrderSearchBy.recipient => text.trim(),
      BusinessOrderSearchBy.phone => businessPhoneSearch(text),
    };
    void update() {
      if (_keyword != keyword) setState(() => _keyword = keyword);
      if (submit && keyword.isNotEmpty) _revealOrders();
    }

    if (submit || keyword.isEmpty) {
      update();
    } else {
      _searchDebounce = Timer(const Duration(milliseconds: 260), update);
    }
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    _search.clear();
    setState(() {
      _keyword = '';
      _actor = null;
      _phase = null;
    });
  }

  bool get _searchTrackingHistory =>
      _searchBy == BusinessOrderSearchBy.tracking &&
      businessTrackingQuery(_keyword) != null;

  void _selectPhase(BusinessOrderPhase? phase) {
    setState(() => _phase = phase);
    _revealOrders();
  }

  void _selectAttention(bool enabled) => setState(() {
    _attentionAt = enabled ? DateTime.now() : null;
    _phase = null;
  });

  void _revealOrders() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _records.currentContext;
      if (mounted && target != null) Scrollable.ensureVisible(target);
    });
  }

  @override
  Widget build(BuildContext context) => BusinessPageBody(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessHeading(
          title: BusinessSection.orders.label,
          actions: [
            IconButton(
              tooltip: BusinessText.refresh,
              icon: const Icon(Icons.refresh),
              onPressed: () => setState(() {
                _members = widget.repository.workspace();
                if (_attentionAt == null) {
                  _chart = widget.repository.orderSamples(_range);
                } else {
                  _attentionAt = DateTime.now();
                }
                _revision++;
              }),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FutureBuilder(
          future: _members,
          builder: (context, snapshot) {
            final people = businessCreators(snapshot.data);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BusinessOrderFilters(
                  range: _range,
                  attention: _attentionAt != null,
                  trackingHistory: _searchTrackingHistory,
                  searchBy: _searchBy,
                  search: _search,
                  actor: _actor,
                  people: people,
                  phase: _phase,
                  onAttention: (enabled) {
                    if (enabled != (_attentionAt != null)) {
                      _selectAttention(enabled);
                    }
                  },
                  onRange: (range) => setState(() {
                    _range = range;
                    _chart = widget.repository.orderSamples(range);
                  }),
                  onSearchBy: (mode) {
                    if (mode == _searchBy) return;
                    _searchDebounce?.cancel();
                    _search.clear();
                    setState(() {
                      _searchBy = mode;
                      _keyword = '';
                    });
                  },
                  onQueryChange: _searchFor,
                  onSubmit: (value) => _searchFor(value, submit: true),
                  onActor: (value) => setState(() => _actor = value),
                  onPhase: (value) => setState(() => _phase = value),
                  reset: _actor != null || _phase != null || _keyword.isNotEmpty
                      ? _resetFilters
                      : null,
                  retryPeople: snapshot.hasError
                      ? () => setState(() {
                          _members = widget.repository.workspace();
                        })
                      : null,
                ),
                const SizedBox(height: 14),
                KeyedSubtree(key: _records, child: _orders(people)),
                const SizedBox(height: 14),
                if (_attentionAt == null && !_searchTrackingHistory)
                  BusinessChartLoad(
                    future: _chart,
                    retry: () => setState(() {
                      _chart = widget.repository.orderSamples(_range);
                    }),
                    render: (rows) => BusinessOrdersCharts(
                      rows: rows,
                      range: _range,
                      selected: _phase,
                      select: _selectPhase,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget _orders(Map<String, String> people) {
    final trackingHistory = _searchTrackingHistory;
    final range = trackingHistory ? null : _range,
        phase = trackingHistory ? null : _phase,
        actor = trackingHistory ? null : _actor,
        keyword = _keyword,
        searchBy = _searchBy,
        attentionAt = trackingHistory ? null : _attentionAt;
    return BusinessRecordList(
      key: ValueKey((
        range,
        phase,
        actor,
        keyword,
        searchBy,
        attentionAt,
        _revision,
      )),
      loadPage: (offset) => widget.repository.orders(
        range,
        phase: phase,
        actor: actor,
        tracking: searchBy == BusinessOrderSearchBy.tracking ? keyword : null,
        recipientName: searchBy == BusinessOrderSearchBy.recipient
            ? keyword
            : null,
        recipientPhone: searchBy == BusinessOrderSearchBy.phone
            ? keyword
            : null,
        attentionAt: attentionAt,
        offset: offset,
      ),
      emptyMessage: trackingHistory
          ? 'Không tìm thấy mã vận đơn trong lịch sử của bạn và doanh nghiệp.'
          : keyword.isEmpty && phase == null && actor == null
          ? attentionAt == null
                ? BusinessText.empty
                : 'Hiện không có đơn cần xử lý.'
          : 'Không tìm thấy đơn phù hợp với bộ lọc.',
      headers: [
        (text: 'Mã vận đơn', width: 2),
        (
          text: attentionAt == null ? 'Trạng thái' : 'Lý do cần xử lý',
          width: 3,
        ),
        (text: 'Người tạo', width: 3),
        (text: attentionAt == null ? 'Thời điểm tạo' : 'Cập nhật', width: 3),
        (text: attentionAt == null ? 'Phí giao' : 'Giờ giao dự kiến', width: 2),
      ],
      cells: (row) => [
        (text: businessOrderTitle(row), width: 2),
        (
          text: attentionAt != null && row['status'] == 'delivering'
              ? BusinessText.lateDelivery
              : [
                  businessOrderStatus(row['status']),
                  if (businessOrderIsPersonal(row)) BusinessText.personalOrder,
                ].join(' · '),
          width: 3,
        ),
        (text: people[row['created_by_user_id']] ?? '—', width: 3),
        (
          text: businessWhen(
            row[attentionAt == null ? 'created_at' : 'updated_at'],
          ),
          width: 3,
        ),
        (
          text: attentionAt == null
              ? businessCurrency(row['delivery_fee'])
              : row['status'] == 'delivering'
              ? businessWhen(row['estimated_delivery_at'])
              : '—',
          width: 2,
        ),
      ],
      open: (row) =>
          context.push('${BusinessSection.orders.path}/${row['id']}'),
    );
  }
}

Map<String, String> businessCreators(BusinessWorkspace? workspace) => {
  for (final member
      in (workspace?.members ?? const <BusinessMembership>[]).reversed)
    if (member.memberId case final String id)
      id: member.memberName ?? member.email,
  if (workspace?.ownerId case final String id) id: BusinessText.owner,
};
