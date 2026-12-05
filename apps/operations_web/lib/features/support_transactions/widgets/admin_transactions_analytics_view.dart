import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../admin/widgets/admin_isometric_reveal.dart';
import '../../admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';
import '../data/transaction_controller.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import 'admin_transactions_selector.dart';
import 'transaction_hud.dart';
import 'transaction_status.dart';

/// Giao diện phân tích tài chính & bảng phân trang tối giản dành riêng cho Admin Giao dịch.
class AdminTransactionsAnalyticsView extends StatefulWidget {
  const AdminTransactionsAnalyticsView({
    required this.controller,
    required this.searchController,
    required this.onOpenTransaction,
    super.key,
  });

  final TransactionController controller;
  final TextEditingController searchController;
  final ValueChanged<SupportTransaction> onOpenTransaction;

  @override
  State<AdminTransactionsAnalyticsView> createState() =>
      _AdminTransactionsAnalyticsViewState();
}

class _AdminTransactionsAnalyticsViewState
    extends State<AdminTransactionsAnalyticsView> {
  static const _pageSize = 15;
  int _page = 0;
  String _datePreset = 'all';
  DateTimeRange? _customRange;
  TransactionGroup? _lastGroup;
  String _lastStatus = 'all';
  String _lastSearch = '';

  void _syncPageReset(TransactionController c) {
    if (_lastGroup != c.group ||
        _lastStatus != c.status ||
        _lastSearch != c.search) {
      _lastGroup = c.group;
      _lastStatus = c.status;
      _lastSearch = c.search;
      _page = 0;
    }
  }

  Future<void> _selectDatePreset(String value) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? start, end;
    if (value == 'custom') {
      final range = await showDateRangePicker(
        context: context,
        initialDateRange: _customRange,
        firstDate: DateTime(2020),
        lastDate: today,
        helpText: TransactionStrings.datesLabel,
      );
      if (!mounted || range == null) return;
      _customRange = range;
      start = range.start;
      end = DateTime(range.end.year, range.end.month, range.end.day + 1);
    } else if (value != 'all') {
      start = DateTime(
        today.year,
        today.month,
        today.day -
            (value == 'today'
                ? 0
                : value == '7'
                ? 6
                : 29),
      );
      end = DateTime(today.year, today.month, today.day + 1);
    }
    setState(() {
      _datePreset = value;
      _page = 0;
    });
    widget.controller.changeDates(start, end);
  }

  Future<void> _nextPage(int totalLoadedPages) async {
    if (_page + 1 < totalLoadedPages) {
      setState(() => _page += 1);
      return;
    }
    if (widget.controller.hasMore && !widget.controller.loadingMore) {
      final beforeCount = widget.controller.rows.length;
      await widget.controller.loadMore();
      if (mounted && widget.controller.rows.length > beforeCount) {
        setState(() => _page += 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    _syncPageReset(controller);
    final rows = controller.rows;
    final emptyLoading = controller.loading && rows.isEmpty;

    final totalAmount = rows.fold<int>(0, (s, r) => s + r.amount);
    final completedCount = rows
        .where((r) => r.status == 'completed' || r.status == 'refunded')
        .length;
    final pendingCount = rows
        .where((r) => r.status == 'pending' || r.status == 'refund_required')
        .length;
    final failedCount = rows
        .where(
          (r) =>
              r.status == 'failed' ||
              r.status == 'expired' ||
              r.status == 'reversed',
        )
        .length;
    final successRatio = rows.isEmpty ? 0.0 : completedCount / rows.length;

    // 6 khung giờ trong ngày
    const bucketLabels = ['00–04', '04–08', '08–12', '12–16', '16–20', '20–24'];
    final totalBuckets = List<double>.filled(6, 0);
    final okBuckets = List<double>.filled(6, 0);
    for (final tx in rows) {
      final idx = (tx.createdAt.toLocal().hour ~/ 4).clamp(0, 5);
      totalBuckets[idx] += 1;
      if (tx.status == 'completed' || tx.status == 'refunded') {
        okBuckets[idx] += 1;
      }
    }

    // Phân bổ theo nguồn giao dịch
    final sourceCounts = <String, int>{};
    for (final tx in rows) {
      sourceCounts[tx.source] = (sourceCounts[tx.source] ?? 0) + 1;
    }
    final sortedSources = sourceCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final totalLoadedPages = rows.isEmpty
        ? 1
        : ((rows.length - 1) ~/ _pageSize) + 1;
    final currentPage = _page.clamp(0, totalLoadedPages - 1);
    final start = currentPage * _pageSize;
    final pageRows = rows.skip(start).take(_pageSize).toList();

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 18,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: ReviewHudColors.cyan,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Text(
                  'Nạp tiền & thanh toán',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!emptyLoading) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ReviewHudColors.emerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: ReviewHudColors.emerald.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    TransactionUi.money(totalAmount),
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: ReviewHudColors.emerald,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ReviewHudColors.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: ReviewHudColors.cyan.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${rows.length} ${TransactionStrings.loaded}',
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: ReviewHudColors.cyan,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: TransactionStrings.refresh,
                color: ReviewHudColors.cyan,
                onPressed: controller.loading ? null : controller.refresh,
                icon: const Icon(Icons.refresh_rounded, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AdminTransactionsSelector(
            status: controller.status,
            showCounts: !emptyLoading,
            totalCount: rows.length,
            totalMoney: TransactionUi.money(totalAmount),
            completedCount: completedCount,
            pendingCount: pendingCount,
            failedCount: failedCount,
            onSelectStatus: controller.changeStatus,
          ),
          const SizedBox(height: 12),
          AdminIsometricReveal(
            selection: '${controller.group.name}:${controller.status}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildChartsRow(
                  bucketLabels: bucketLabels,
                  totalBuckets: totalBuckets,
                  okBuckets: okBuckets,
                  sortedSources: sortedSources,
                  totalRows: rows.length,
                  completedCount: completedCount,
                  successRatio: successRatio,
                ),
                const SizedBox(height: 12),
                _buildFilterBar(controller),
                const SizedBox(height: 10),
                if (controller.loading || controller.loadingMore)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: ReviewHudColors.cyan,
                    backgroundColor: ReviewHudColors.surfaceSubtle,
                  ),
                if (controller.error != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xEB071428),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: ReviewHudColors.red.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            controller.error!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: ReviewHudColors.red,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: controller.loading
                              ? null
                              : controller.refresh,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text(TransactionStrings.refresh),
                        ),
                      ],
                    ),
                  )
                else if (!controller.loading && rows.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: const Color(0xEB071428),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ReviewHudColors.border),
                    ),
                    child: Center(
                      child: Text(
                        TransactionStrings.empty,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else if (pageRows.isNotEmpty)
                  RepaintBoundary(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xEB071428),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ReviewHudColors.border),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 860;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (wide)
                                Container(
                                  color: const Color(0x88040D1E),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    children: [
                                      _hdr('MÃ GIAO DỊCH', 3),
                                      _hdr('LOẠI / NGƯỜI DÙNG', 4),
                                      _hdr('SỐ TIỀN', 2),
                                      _hdr('TRẠNG THÁI', 2),
                                      _hdr('THỜI GIAN', 2),
                                      const SizedBox(width: 24),
                                    ],
                                  ),
                                ),
                              for (final tx in pageRows) ...[
                                const Divider(
                                  height: 1,
                                  color: ReviewHudColors.borderSubtle,
                                ),
                                _TxDataRow(
                                  tx: tx,
                                  serverNow: controller.serverNow,
                                  wide: wide,
                                  onTap: () => widget.onOpenTransaction(tx),
                                ),
                              ],
                              const Divider(
                                height: 1,
                                color: ReviewHudColors.borderSubtle,
                              ),
                              LookupPaginationBar(
                                summary:
                                    '${start + 1}–${start + pageRows.length} / ${rows.length}${controller.hasMore ? '+' : ''} giao dịch',
                                pageText:
                                    'Trang ${currentPage + 1} / $totalLoadedPages${controller.hasMore ? '+' : ''}',
                                previousLabel: 'Trang trước',
                                nextLabel:
                                    controller.hasMore &&
                                        currentPage + 1 == totalLoadedPages
                                    ? TransactionStrings.more
                                    : 'Trang sau',
                                canPrevious: currentPage > 0,
                                canNext:
                                    !controller.loadingMore &&
                                    (currentPage + 1 < totalLoadedPages ||
                                        controller.hasMore),
                                onPrevious: () =>
                                    setState(() => _page = currentPage - 1),
                                onNext: () => _nextPage(totalLoadedPages),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartsRow({
    required List<String> bucketLabels,
    required List<double> totalBuckets,
    required List<double> okBuckets,
    required List<MapEntry<String, int>> sortedSources,
    required int totalRows,
    required int completedCount,
    required double successRatio,
  }) {
    final flowCard = LookupChartCard(
      title: 'Lưu lượng theo khung giờ',
      child: LookupComboBarLineChart(
        labels: bucketLabels,
        barValues: totalBuckets,
        lineValues: okBuckets,
        height: 132,
      ),
    );

    final sourceCard = LookupChartCard(
      title: 'Cơ cấu nguồn giao dịch',
      child: LookupDonutChart(
        size: 112,
        centerValue: '$totalRows',
        centerLabel: 'ĐÃ TẢI',
        segments: sortedSources.isEmpty
            ? const [
                LookupDonutSegment(
                  label: 'Chưa có dữ liệu',
                  count: 0,
                  color: Color(0xFF334155),
                ),
              ]
            : [
                for (final entry in sortedSources)
                  LookupDonutSegment(
                    label: TransactionUi.source(entry.key),
                    count: entry.value,
                    color: transactionSourceHudColor(entry.key),
                  ),
              ],
      ),
    );

    final gaugeCard = LookupChartCard(
      title: 'Tỷ lệ đối soát đạt',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: LookupRadialGauge(
            ratio: successRatio,
            centerText: totalRows > 0
                ? '${(successRatio * 100).round()}%'
                : '—',
            caption: 'ĐẠT',
            subText: '$completedCount / $totalRows GD',
            color: ReviewHudColors.emerald,
            size: 98,
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1000) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: flowCard),
              const SizedBox(width: 12),
              Expanded(flex: 4, child: sourceCard),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: gaugeCard),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            flowCard,
            const SizedBox(height: 10),
            sourceCard,
            const SizedBox(height: 10),
            gaugeCard,
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(TransactionController controller) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xEB071428),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: ReviewHudColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final group in TransactionGroup.values)
              InkWell(
                key: ValueKey('admin-tx-group-${group.name}'),
                onTap: () => controller.changeGroup(group),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: controller.group == group
                        ? ReviewHudColors.cyan.withValues(alpha: 0.18)
                        : ReviewHudColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: controller.group == group
                          ? ReviewHudColors.cyan
                          : ReviewHudColors.border,
                    ),
                  ),
                  child: Text(
                    TransactionUi.group(group),
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      letterSpacing: 0,
                      color: controller.group == group
                          ? ReviewHudColors.cyan
                          : ReviewHudColors.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: TextField(
                key: const Key('transaction-search'),
                controller: widget.searchController,
                maxLength: 120,
                onChanged: controller.changeSearch,
                style: AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.text,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: TransactionStrings.search,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 17,
                    color: ReviewHudColors.cyan,
                  ),
                  suffixIcon: widget.searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: TransactionStrings.clearSearch,
                          onPressed: () {
                            widget.searchController.clear();
                            controller.changeSearch('');
                          },
                          icon: const Icon(Icons.close_rounded, size: 15),
                        ),
                ),
              ),
            ),
            TransactionHudMenu<String>(
              tooltip: TransactionStrings.status,
              icon: Icons.flag_outlined,
              value: controller.status,
              choices: {
                'all': TransactionStrings.allStatuses,
                for (final status in const [
                  'pending',
                  'completed',
                  'failed',
                  'expired',
                  'refund_required',
                  'refunded',
                  'reversed',
                ])
                  status: TransactionUi.status(status),
              },
              onSelected: controller.changeStatus,
            ),
            TransactionHudMenu<String>(
              tooltip: TransactionStrings.datesLabel,
              icon: Icons.date_range_outlined,
              value: _datePreset,
              choices: const {
                'all': TransactionStrings.allDates,
                'today': TransactionStrings.today,
                '7': TransactionStrings.sevenDays,
                '30': TransactionStrings.thirtyDays,
                'custom': TransactionStrings.customDates,
              },
              onSelected: _selectDatePreset,
            ),
          ],
        ),
      ],
    ),
  );

  Widget _hdr(String label, int flex) => Expanded(
    flex: flex,
    child: Text(
      label,
      style: AppTextStyles.mono.copyWith(
        fontSize: 10,
        letterSpacing: 0.6,
        color: ReviewHudColors.textMuted,
      ),
    ),
  );
}

class _TxDataRow extends StatelessWidget {
  const _TxDataRow({
    required this.tx,
    required this.serverNow,
    required this.wide,
    required this.onTap,
  });

  final SupportTransaction tx;
  final DateTime serverNow;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = transactionStatusHudColor(tx.status);
    final overdue = tx.isOverdue(serverNow);
    return InkWell(
      key: ValueKey('admin-tx-${tx.key}'),
      onTap: onTap,
      hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: wide
            ? Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.displayReference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: ReviewHudColors.cyan,
                          ),
                        ),
                        if (tx.trackingCode != null)
                          Text(
                            tx.trackingCode!,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10,
                              color: ReviewHudColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          TransactionUi.kind(tx),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${TransactionUi.source(tx.source)} · ${tx.displayUser}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 11,
                            color: ReviewHudColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      TransactionUi.money(tx.amount),
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tone,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        TransactionStatus(tx.status),
                        if (overdue)
                          Text(
                            'Quá hạn',
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: ReviewHudColors.red,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      TransactionUi.date(tx.createdAt),
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10.5,
                        color: ReviewHudColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 24,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tx.displayReference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ReviewHudColors.cyan,
                          ),
                        ),
                      ),
                      Text(
                        TransactionUi.money(tx.amount),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: tone,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TransactionStatus(tx.status),
                      Text(
                        TransactionUi.kind(tx),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                      Text(
                        TransactionUi.date(tx.createdAt),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10,
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
