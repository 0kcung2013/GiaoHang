import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import '../data/business_analytics.dart';
import '../dialogs/business_finance_record_dialog.dart';
import '../dialogs/business_wallet_topup_dialog.dart';
import '../widgets/business_finance_charts.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_pending_cod_list.dart';
import '../widgets/business_range_controls.dart';
import '../widgets/business_record_list.dart';
import '../widgets/business_section_charts.dart';
import '../widgets/business_ledger_filters.dart';
import '../widgets/business_settlement_cards.dart';
import '../widgets/business_wallet_card.dart';

class BusinessFinanceScreen extends StatefulWidget {
  const BusinessFinanceScreen({
    super.key,
    required this.repository,
    required this.period,
    this.initialView,
    this.initialRange,
    this.orderId,
    this.orderCode,
  });
  final BusinessRepository repository;
  final BusinessPeriod period;
  final BusinessFinanceView? initialView;
  final DateTimeRange? initialRange;
  final String? orderId, orderCode;

  @override
  State<BusinessFinanceScreen> createState() => _BusinessFinanceScreenState();
}

class _BusinessFinanceScreenState extends State<BusinessFinanceScreen> {
  late DateTimeRange _range = widget.initialRange ?? widget.period.range();
  late String? _orderId = widget.orderId;
  late BusinessFinanceView? _view = widget.initialView;
  late Future<BusinessFinanceSnapshot> _money = widget.repository
      .financeSnapshot(_range);
  late Future<BusinessSettlement> _settlement = _loadSettlement();
  late Future<int> _balance = widget.repository.walletBalance();
  BusinessWalletCheckout? _checkout;
  BusinessActivity _activity = BusinessActivity.transactions;
  String? _transactionType;
  final _search = TextEditingController();
  final _ledger = GlobalKey();
  bool _showPending = false;
  bool _searchRecentYear = false;
  String _query = '';
  Timer? _debounce;
  int _revision = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<BusinessSettlement> _loadSettlement() =>
      _money.then(widget.repository.settlement);

  void _searchFor(String value, {bool submit = false}) {
    _debounce?.cancel();
    void update() => setState(() {
      _query = value.trim();
      if (_query.isEmpty) _searchRecentYear = false;
    });
    if (submit || value.trim().isEmpty) {
      update();
    } else {
      _debounce = Timer(const Duration(milliseconds: 260), update);
    }
  }

  void _reload(DateTimeRange range, {bool refreshBalance = false}) =>
      setState(() {
        if (range != _range) _searchRecentYear = false;
        _range = range;
        if (refreshBalance && _orderId == null) {
          _balance = widget.repository.walletBalance();
        }
        _money = widget.repository.financeSnapshot(range);
        _settlement = _loadSettlement();
        _revision++;
      });

  Future<void> _topup() => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BusinessWalletTopupDialog(
      repository: widget.repository,
      checkout: _checkout,
      onCheckout: (checkout) {
        if (mounted) setState(() => _checkout = checkout);
      },
      onCredited: () {
        if (mounted) {
          setState(() {
            _balance = widget.repository.walletBalance();
            _revision++;
          });
        }
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final range = _range,
        activity = _activity,
        query = _query,
        orderId = _orderId;
    final type = activity == BusinessActivity.transactions
        ? _transactionType
        : null;
    final today = BusinessPeriod.today.range().end;
    final recentYear = DateTimeRange(
      start: DateTime(today.year, today.month, today.day - 364),
      end: today,
    );
    final searchRange = _searchRecentYear ? recentYear : range;
    return BusinessPageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BusinessHeading(
            title: BusinessSection.finance.label,
            actions: [
              if (orderId == null)
                TextButton.icon(
                  onPressed: () {
                    final target = _ledger.currentContext;
                    if (target != null) Scrollable.ensureVisible(target);
                  },
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text('Tra giao dịch'),
                ),
              IconButton(
                tooltip: BusinessText.refresh,
                onPressed: () => _reload(range, refreshBalance: true),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (orderId == null) ...[
            BusinessWalletCard(
              balance: _balance,
              topup: _topup,
              retry: () => setState(() {
                _balance = widget.repository.walletBalance();
              }),
              resumeTopup: _checkout != null,
            ),
            const SizedBox(height: 14),
          ],
          BusinessRangeControls(range: range, change: _reload),
          const SizedBox(height: 14),
          if (orderId == null) ...[
            BusinessChartLoad(
              future: _settlement,
              retry: () => setState(() {
                _settlement = _loadSettlement();
              }),
              render: (totals) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BusinessSettlementCards(
                    totals: totals,
                    pendingExpanded: _showPending,
                    togglePending: () => setState(() {
                      _showPending = !_showPending;
                    }),
                  ),
                  if (_showPending) ...[
                    const SizedBox(height: 14),
                    BusinessPendingCodList(
                      key: ObjectKey(totals),
                      totals: totals,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            BusinessChartLoad(
              future: _money,
              retry: () => _reload(range),
              render: (snapshot) => BusinessFinanceCharts(
                snapshot: snapshot,
                range: range,
                focus: _view,
                select: (view) => setState(() => _view = view),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => context.go(
                  BusinessSection.reports.location({
                    'period': widget.period.name,
                    'start': range.start.toIso8601String().split('T').first,
                    'end': range.end.toIso8601String().split('T').first,
                  }),
                ),
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Mở bảng kê'),
              ),
            ),
            const SizedBox(height: 14),
          ],
          BusinessLedgerFilters(
            key: _ledger,
            activity: activity,
            type: type,
            search: _search,
            onActivity: (value) => setState(() => _activity = value),
            onType: (value) => setState(() => _transactionType = value),
            onQuery: _searchFor,
            onSubmit: (value) => _searchFor(value, submit: true),
            orderCode: orderId == null ? null : widget.orderCode ?? orderId,
            clearOrder: () => setState(() => _orderId = null),
            backToPeriod: _searchRecentYear
                ? () => setState(() => _searchRecentYear = false)
                : null,
          ),
          const SizedBox(height: 10),
          BusinessRecordList(
            key: ValueKey((
              searchRange,
              activity,
              query,
              type,
              orderId,
              _revision,
            )),
            loadPage: (offset) => widget.repository.financeRecords(
              activity,
              searchRange,
              query: query,
              type: type,
              orderId: orderId,
              offset: offset,
            ),
            emptyMessage: query.isEmpty && type == null && orderId == null
                ? BusinessText.empty
                : 'Không tìm thấy bản ghi phù hợp.',
            emptyAction:
                !_searchRecentYear && range.start.isAfter(recentYear.start)
                ? (
                    label: 'Tìm trong 365 ngày gần nhất',
                    run: () => setState(() => _searchRecentYear = true),
                  )
                : null,
            headers: [
              (text: 'Nội dung', width: 4),
              (text: 'Mã tham chiếu', width: 3),
              (text: 'Thời điểm', width: 3),
              if (activity == BusinessActivity.transactions)
                (text: 'Biến động ví', width: 2),
            ],
            cells: (row) => [
              (text: businessFinanceEvent(row), width: 4),
              (text: businessFinanceReference(row), width: 3),
              (text: businessWhen(row['created_at']), width: 3),
              if (activity == BusinessActivity.transactions)
                (text: businessCurrency(row['available_delta']), width: 2),
            ],
            open: (row) => showBusinessFinanceRecord(context, row),
          ),
        ],
      ),
    );
  }
}
