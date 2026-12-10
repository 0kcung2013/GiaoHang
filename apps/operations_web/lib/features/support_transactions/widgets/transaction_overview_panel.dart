import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import 'transaction_hud.dart';

/// Bảng tổng quan dòng tiền phong cách Light Operations hiển thị ở cột phải desktop
/// khi chưa chọn một giao dịch cụ thể. Toàn bộ số liệu và biểu đồ đều tính từ dữ liệu thật.
class TransactionOverviewPanel extends StatelessWidget {
  const TransactionOverviewPanel({
    required this.group,
    required this.activeStatus,
    required this.rows,
    required this.serverNow,
    required this.onSelectStatus,
    required this.onOpenTransaction,
    super.key,
  });

  final TransactionGroup group;
  final String activeStatus;
  final List<SupportTransaction> rows;
  final DateTime serverNow;
  final ValueChanged<String> onSelectStatus;
  final ValueChanged<SupportTransaction> onOpenTransaction;

  @override
  Widget build(BuildContext context) {
    final total = rows.length;
    final completed = rows
        .where((r) => r.status == 'completed' || r.status == 'refunded')
        .toList();
    final pending = rows
        .where((r) => r.status == 'pending' || r.status == 'refund_required')
        .toList();
    final failed = rows
        .where(
          (r) =>
              r.status == 'failed' ||
              r.status == 'expired' ||
              r.status == 'reversed',
        )
        .toList();
    final overdue = rows.where((r) => r.isOverdue(serverNow)).toList();

    final sumAll = rows.fold<int>(0, (s, r) => s + r.amount);
    final sumCompleted = completed.fold<int>(0, (s, r) => s + r.amount);
    final sumPending = pending.fold<int>(0, (s, r) => s + r.amount);
    final sumFailed = failed.fold<int>(0, (s, r) => s + r.amount);
    final successRate = total == 0 ? 0.0 : completed.length / total;

    final segments = <_TxSegment>[
      _TxSegment(
        statusKey: 'completed',
        label: 'Thành công / Đã hoàn',
        count: completed.length,
        tone: SupportWorkColors.success,
        soft: SupportWorkColors.successSoft,
        border: SupportWorkColors.successBorder,
      ),
      _TxSegment(
        statusKey: 'pending',
        label: 'Đang chờ / Cần hoàn',
        count: pending.length,
        tone: SupportWorkColors.warning,
        soft: SupportWorkColors.warningSoft,
        border: SupportWorkColors.warningBorder,
      ),
      _TxSegment(
        statusKey: 'failed',
        label: 'Thất bại / Hết hạn',
        count: failed.length,
        tone: SupportWorkColors.error,
        soft: SupportWorkColors.errorSoft,
        border: SupportWorkColors.errorBorder,
      ),
    ];

    final kindBuckets = <String, ({int count, int amount})>{};
    final sourceBuckets = <String, int>{};
    for (final tx in rows) {
      final k = TransactionUi.kind(tx);
      final prev = kindBuckets[k] ?? (count: 0, amount: 0);
      kindBuckets[k] = (count: prev.count + 1, amount: prev.amount + tx.amount);
      final src = TransactionUi.source(tx.source);
      sourceBuckets[src] = (sourceBuckets[src] ?? 0) + 1;
    }
    final sortedKinds = kindBuckets.entries.toList()
      ..sort((a, b) => b.value.amount.compareTo(a.value.amount));
    const barPalette = [
      SupportWorkColors.cyan,
      SupportWorkColors.success,
      SupportWorkColors.warning,
      Color(0xFF7C3AED),
      SupportWorkColors.error,
    ];
    final barItems = [
      for (var i = 0; i < sortedKinds.length && i < 5; i++)
        (
          label: sortedKinds[i].key,
          count: sortedKinds[i].value.count,
          amount: sortedKinds[i].value.amount,
          color: barPalette[i % barPalette.length],
        ),
    ];

    final timeSeries = _buildTimeSeries(rows);

    final watchList = [...rows]
      ..sort((a, b) {
        final aScore = a.isOverdue(serverNow)
            ? 0
            : a.status == 'refund_required' || a.status == 'failed'
            ? 1
            : a.status == 'pending'
            ? 2
            : 3;
        final bScore = b.isOverdue(serverNow)
            ? 0
            : b.status == 'refund_required' || b.status == 'failed'
            ? 1
            : b.status == 'pending'
            ? 2
            : 3;
        if (aScore != bScore) return aScore.compareTo(bScore);
        return b.createdAt.compareTo(a.createdAt);
      });
    final topWatch = watchList.take(4).toList();
    final alertItems = rows
        .where(
          (r) =>
              r.isOverdue(serverNow) ||
              r.status == 'refund_required' ||
              r.status == 'pending' ||
              r.status == 'failed',
        )
        .toList();
    final topAlertTx = watchList.isEmpty ? null : watchList.first;

    return SingleChildScrollView(
      key: const Key('transaction-overview-panel'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Thẻ tổng giá trị dòng tiền + 3 chỉ số + cảnh báo đối soát
          _OverviewCard(
            title:
                'TỔNG GIÁ TRỊ DÒNG TIỀN · ${TransactionUi.group(group).toUpperCase()}',
            trailing: activeStatus != 'all'
                ? TextButton.icon(
                    onPressed: () => onSelectStatus('all'),
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 14),
                    label: Text(
                      'Bỏ lọc (${TransactionUi.status(activeStatus)})',
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: SupportWorkColors.error,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      textStyle: SupportWorkText.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          TransactionUi.money(sumAll),
                          style: SupportWorkText.mono(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: SupportWorkColors.cyanSoft,
                            borderRadius: SupportWorkRadius.pillBorder,
                            border: Border.all(
                              color: SupportWorkColors.cyanBorder,
                            ),
                          ),
                          child: Text(
                            '$total giao dịch',
                            style: SupportWorkText.mono(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: SupportWorkColors.cyan,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: SupportWorkColors.successSoft,
                        borderRadius: SupportWorkRadius.pillBorder,
                        border: Border.all(
                          color: SupportWorkColors.successBorder,
                        ),
                      ),
                      child: Text(
                        'Thành công ${(successRate * 100).round()}%',
                        style: SupportWorkText.sans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: SupportWorkColors.bgPage,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.border),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final items = [
                        _TriAmountStat(
                          label: 'Thành công / Đã hoàn',
                          amount: sumCompleted,
                          color: SupportWorkColors.success,
                        ),
                        _TriAmountStat(
                          label: 'Đang chờ / Cần hoàn',
                          amount: sumPending,
                          color: SupportWorkColors.warning,
                        ),
                        _TriAmountStat(
                          label: 'Thất bại / Hết hạn',
                          amount: sumFailed,
                          color: SupportWorkColors.error,
                        ),
                      ];
                      if (constraints.maxWidth < 430) {
                        return Wrap(
                          spacing: 16,
                          runSpacing: 10,
                          alignment: WrapAlignment.spaceAround,
                          children: items,
                        );
                      }
                      return Row(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0)
                              Container(
                                width: 1,
                                height: 30,
                                color: SupportWorkColors.border,
                              ),
                            Expanded(child: items[i]),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _ReconciliationBanner(
                  alertCount: alertItems.length,
                  overdueCount: overdue.length,
                  topAlertTx: topAlertTx,
                  onTapAlert: topAlertTx == null
                      ? null
                      : () => onOpenTransaction(topAlertTx),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Hàng biểu đồ phân tích trạng thái (Donut + Bộ lọc nhanh) & Cơ cấu loại/nguồn
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 640;
              final statusWidth = twoCols
                  ? (constraints.maxWidth - 12) * (11 / 21) - 24
                  : constraints.maxWidth - 24;
              final statusPanel = _OverviewCard(
                title: 'TỶ LỆ TRẠNG THÁI GIAO DỊCH',
                child: _StatusDonutAndBreakdown(
                  total: total,
                  segments: segments,
                  activeStatus: activeStatus,
                  sideBySide: statusWidth >= 300,
                  onSelectStatus: onSelectStatus,
                ),
              );
              final structurePanel = _OverviewCard(
                title: 'CƠ CẤU THEO LOẠI & NGUỒN',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _LightGroupedBarChart(items: barItems),
                    if (sourceBuckets.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: SupportWorkColors.border),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (var i = 0; i < sourceBuckets.length; i++)
                            _SourceLegendChip(
                              label: sourceBuckets.keys.elementAt(i),
                              count: sourceBuckets.values.elementAt(i),
                              total: total,
                              color: barPalette[(i + 1) % barPalette.length],
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: statusPanel),
                    const SizedBox(width: 12),
                    Expanded(flex: 10, child: structurePanel),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  statusPanel,
                  const SizedBox(height: 12),
                  structurePanel,
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // 3. Hàng biểu đồ xu hướng dòng tiền & so sánh trạng thái
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 600;
              final wavePanel = _OverviewCard(
                title: 'XU HƯỚNG GIÁ TRỊ GIAO DỊCH',
                child: _LightAreaTrendChart(
                  labels: timeSeries.labels,
                  values: timeSeries.totals,
                  color: SupportWorkColors.cyan,
                ),
              );
              final comparePanel = _OverviewCard(
                title: 'SO SÁNH THEO TRẠNG THÁI',
                child: _LightMultiLineChart(
                  labels: timeSeries.labels,
                  completedSeries: timeSeries.completed,
                  pendingSeries: timeSeries.pending,
                  failedSeries: timeSeries.failed,
                ),
              );
              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: wavePanel),
                    const SizedBox(width: 12),
                    Expanded(child: comparePanel),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  wavePanel,
                  const SizedBox(height: 12),
                  comparePanel,
                ],
              );
            },
          ),

          // 4. Danh sách giao dịch cần chú ý & mới nhất
          if (topWatch.isNotEmpty) ...[
            const SizedBox(height: 12),
            _OverviewCard(
              title: 'GIAO DỊCH CẦN CHÚ Ý & MỚI NHẤT',
              child: Column(
                children: [
                  for (var i = 0; i < topWatch.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: SupportWorkColors.border),
                    _WatchRow(
                      tx: topWatch[i],
                      serverNow: serverNow,
                      onTap: () => onOpenTransaction(topWatch[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  _TimeSeriesData _buildTimeSeries(List<SupportTransaction> items) {
    if (items.isEmpty) {
      return const _TimeSeriesData(
        labels: [],
        totals: [],
        completed: [],
        pending: [],
        failed: [],
      );
    }
    final sorted = [...items]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    String dayKey(DateTime dt) {
      final l = dt.toLocal();
      return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
    }

    final distinctDays = sorted.map((t) => dayKey(t.createdAt)).toSet();
    final byHour = distinctDays.length <= 1;

    String bucketKey(DateTime dt) {
      final l = dt.toLocal();
      if (byHour) return '${l.hour.toString().padLeft(2, '0')}h';
      return dayKey(dt);
    }

    final buckets =
        <String, ({double total, double ok, double pending, double fail})>{};
    for (final tx in sorted) {
      final key = bucketKey(tx.createdAt);
      final prev =
          buckets[key] ?? (total: 0.0, ok: 0.0, pending: 0.0, fail: 0.0);
      final amt = tx.amount.toDouble();
      final isOk = tx.status == 'completed' || tx.status == 'refunded';
      final isPending =
          tx.status == 'pending' || tx.status == 'refund_required';
      buckets[key] = (
        total: prev.total + amt,
        ok: prev.ok + (isOk ? amt : 0),
        pending: prev.pending + (isPending ? amt : 0),
        fail: prev.fail + (!isOk && !isPending ? amt : 0),
      );
    }

    final entries = buckets.entries.toList();
    final trimmed = entries.length > 7
        ? entries.sublist(entries.length - 7)
        : entries;
    return _TimeSeriesData(
      labels: [for (final e in trimmed) e.key],
      totals: [for (final e in trimmed) e.value.total],
      completed: [for (final e in trimmed) e.value.ok],
      pending: [for (final e in trimmed) e.value.pending],
      failed: [for (final e in trimmed) e.value.fail],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      border: Border.all(color: SupportWorkColors.border),
      boxShadow: SupportWorkColors.cardShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _TriAmountStat extends StatelessWidget {
  const _TriAmountStat({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SupportWorkText.sans(
          fontSize: 11,
          color: SupportWorkColors.textMuted,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        TransactionUi.money(amount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SupportWorkText.mono(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    ],
  );
}

class _ReconciliationBanner extends StatelessWidget {
  const _ReconciliationBanner({
    required this.alertCount,
    required this.overdueCount,
    required this.topAlertTx,
    required this.onTapAlert,
  });

  final int alertCount;
  final int overdueCount;
  final SupportTransaction? topAlertTx;
  final VoidCallback? onTapAlert;

  @override
  Widget build(BuildContext context) {
    final hasAlert = alertCount > 0;
    final fg = overdueCount > 0
        ? SupportWorkColors.error
        : hasAlert
        ? SupportWorkColors.warning
        : SupportWorkColors.success;
    final bg = overdueCount > 0
        ? SupportWorkColors.errorSoft
        : hasAlert
        ? SupportWorkColors.warningSoft
        : SupportWorkColors.successSoft;
    final border = overdueCount > 0
        ? SupportWorkColors.errorBorder
        : hasAlert
        ? SupportWorkColors.warningBorder
        : SupportWorkColors.successBorder;
    final tx = topAlertTx;

    return Material(
      color: bg,
      borderRadius: SupportWorkRadius.controlBorder,
      child: InkWell(
        onTap: onTapAlert,
        borderRadius: SupportWorkRadius.controlBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Icon(
                hasAlert
                    ? Icons.warning_amber_rounded
                    : Icons.verified_outlined,
                size: 18,
                color: fg,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasAlert
                          ? 'Cần đối soát: $alertCount giao dịch · $overdueCount quá hạn chờ'
                          : 'Dòng tiền ổn định · 0 giao dịch quá hạn',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    if (tx != null && hasAlert)
                      Text(
                        'Ưu tiên: ${tx.displayReference} · ${TransactionUi.status(tx.status)} (${TransactionUi.money(tx.amount)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          fontSize: 11.5,
                          color: SupportWorkColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (tx != null && hasAlert)
                Icon(Icons.chevron_right_rounded, size: 18, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeSeriesData {
  const _TimeSeriesData({
    required this.labels,
    required this.totals,
    required this.completed,
    required this.pending,
    required this.failed,
  });

  final List<String> labels;
  final List<double> totals;
  final List<double> completed;
  final List<double> pending;
  final List<double> failed;
}

class _TxSegment {
  const _TxSegment({
    required this.statusKey,
    required this.label,
    required this.count,
    required this.tone,
    required this.soft,
    required this.border,
  });

  final String statusKey;
  final String label;
  final int count;
  final Color tone;
  final Color soft;
  final Color border;
}

class _StatusDonutAndBreakdown extends StatelessWidget {
  const _StatusDonutAndBreakdown({
    required this.total,
    required this.segments,
    required this.activeStatus,
    required this.sideBySide,
    required this.onSelectStatus,
  });

  final int total;
  final List<_TxSegment> segments;
  final String activeStatus;
  final bool sideBySide;
  final ValueChanged<String> onSelectStatus;

  @override
  Widget build(BuildContext context) {
    final donut = SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(112),
            painter: _LightDonutPainter(total: total, segments: segments),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$total',
                style: SupportWorkText.mono(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.text,
                ),
              ),
              Text(
                'ĐÃ TẢI',
                style: SupportWorkText.sans(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: SupportWorkColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final rows = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final seg in segments) ...[
          _StatusFilterRow(
            segment: seg,
            total: total,
            selected: activeStatus == seg.statusKey,
            onTap: () => onSelectStatus(
              activeStatus == seg.statusKey ? 'all' : seg.statusKey,
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );

    if (!sideBySide) {
      return Column(children: [donut, const SizedBox(height: 10), rows]);
    }
    return Row(
      children: [
        donut,
        const SizedBox(width: 14),
        Expanded(child: rows),
      ],
    );
  }
}

class _StatusFilterRow extends StatelessWidget {
  const _StatusFilterRow({
    required this.segment,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final _TxSegment segment;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : segment.count / total;
    final pct = (ratio * 100).round();
    return Material(
      color: selected ? segment.soft : SupportWorkColors.bgPage,
      borderRadius: SupportWorkRadius.controlBorder,
      child: InkWell(
        key: Key('overview-tx-status-${segment.statusKey}'),
        onTap: onTap,
        borderRadius: SupportWorkRadius.controlBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(
              color: selected ? segment.tone : SupportWorkColors.border,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: segment.tone,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      segment.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    Text(
                      '${segment.count} GD · $pct%',
                      style: SupportWorkText.mono(
                        color: segment.tone,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 6,
                child: ClipRRect(
                  borderRadius: SupportWorkRadius.pillBorder,
                  child: LinearProgressIndicator(
                    value: ratio.clamp(0.0, 1.0),
                    backgroundColor: SupportWorkColors.panelElevated,
                    color: segment.tone,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LightDonutPainter extends CustomPainter {
  const _LightDonutPainter({required this.total, required this.segments});

  final int total;
  final List<_TxSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) / 2) - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = SupportWorkColors.panelElevated
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12,
    );
    if (total <= 0) return;

    var startAngle = -math.pi / 2;
    const gap = 0.05;
    final nonZero = segments.where((s) => s.count > 0).toList();
    final totalGap = nonZero.length > 1 ? gap * nonZero.length : 0.0;
    final usable = (2 * math.pi) - totalGap;

    for (final seg in nonZero) {
      final sweep = usable * (seg.count / total);
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = seg.tone
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.butt,
      );
      startAngle += sweep + (nonZero.length > 1 ? gap : 0);
    }
  }

  @override
  bool shouldRepaint(covariant _LightDonutPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.segments != segments;
}

class _LightGroupedBarChart extends StatelessWidget {
  const _LightGroupedBarChart({required this.items});

  final List<({String label, int count, int amount, Color color})> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SizedBox(
        height: 96,
        child: Center(
          child: Text(
            'Chưa có giao dịch theo loại.',
            style: SupportWorkText.sans(
              fontSize: 12,
              color: SupportWorkColors.textMuted,
            ),
          ),
        ),
      );
    }
    final maxAmount = items.fold<int>(
      1,
      (m, e) => math.max(m, e.amount.abs()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  items[i].label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${items[i].count} GD · ${TransactionUi.money(items[i].amount)}',
                style: SupportWorkText.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: SupportWorkRadius.pillBorder,
            child: LinearProgressIndicator(
              minHeight: 7,
              value: (items[i].amount.abs() / maxAmount).clamp(0.05, 1.0),
              backgroundColor: SupportWorkColors.panelElevated,
              color: items[i].color,
            ),
          ),
        ],
      ],
    );
  }
}

class _LightAreaTrendChart extends StatelessWidget {
  const _LightAreaTrendChart({
    required this.labels,
    required this.values,
    required this.color,
  });

  final List<String> labels;
  final List<double> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: 112,
        child: Center(
          child: Text(
            'Chưa có dữ liệu xu hướng trong bộ lọc.',
            style: SupportWorkText.sans(
              fontSize: 12,
              color: SupportWorkColors.textMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 96,
          child: CustomPaint(
            painter: _AreaTrendPainter(values: values, color: color),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in labels)
              Text(
                label,
                style: SupportWorkText.mono(
                  fontSize: 10,
                  color: SupportWorkColors.textMuted,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AreaTrendPainter extends CustomPainter {
  const _AreaTrendPainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = SupportWorkColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = (size.height - 8) * (i / 2) + 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    if (values.isEmpty) return;
    final maxVal = values.fold<double>(1, math.max);
    final count = values.length;
    final points = <Offset>[
      for (var i = 0; i < count; i++)
        Offset(
          count == 1 ? size.width / 2 : (i / (count - 1)) * size.width,
          size.height - 8 - ((values[i] / maxVal) * (size.height - 16)),
        ),
    ];

    if (points.length >= 2) {
      final line = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final prev = points[i - 1];
        final curr = points[i];
        final midX = (prev.dx + curr.dx) / 2;
        line.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
      }
      final fill = Path.from(line)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.02),
            ],
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final pt in points) {
      canvas.drawCircle(pt, 3.5, Paint()..color = SupportWorkColors.panel);
      canvas.drawCircle(
        pt,
        3.5,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AreaTrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

class _LightMultiLineChart extends StatelessWidget {
  const _LightMultiLineChart({
    required this.labels,
    required this.completedSeries,
    required this.pendingSeries,
    required this.failedSeries,
  });

  final List<String> labels;
  final List<double> completedSeries;
  final List<double> pendingSeries;
  final List<double> failedSeries;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) {
      return SizedBox(
        height: 112,
        child: Center(
          child: Text(
            'Chưa có dữ liệu so sánh trạng thái.',
            style: SupportWorkText.sans(
              fontSize: 12,
              color: SupportWorkColors.textMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: const [
            _SeriesLegend(label: 'Thành công', color: SupportWorkColors.success),
            _SeriesLegend(label: 'Đang chờ', color: SupportWorkColors.warning),
            _SeriesLegend(label: 'Thất bại', color: SupportWorkColors.error),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 82,
          child: CustomPaint(
            painter: _MultiLinePainter(
              completed: completedSeries,
              pending: pendingSeries,
              failed: failedSeries,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final label in labels)
              Text(
                label,
                style: SupportWorkText.mono(
                  fontSize: 10,
                  color: SupportWorkColors.textMuted,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SeriesLegend extends StatelessWidget {
  const _SeriesLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: SupportWorkText.sans(
          fontSize: 10.5,
          color: SupportWorkColors.textSecondary,
        ),
      ),
    ],
  );
}

class _MultiLinePainter extends CustomPainter {
  const _MultiLinePainter({
    required this.completed,
    required this.pending,
    required this.failed,
  });

  final List<double> completed;
  final List<double> pending;
  final List<double> failed;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = SupportWorkColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = (size.height - 6) * (i / 2) + 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final all = [...completed, ...pending, ...failed];
    final maxVal = all.fold<double>(1, math.max);

    void drawSeries(List<double> values, Color color) {
      if (values.isEmpty) return;
      final count = values.length;
      final pts = <Offset>[
        for (var i = 0; i < count; i++)
          Offset(
            count == 1 ? size.width / 2 : (i / (count - 1)) * size.width,
            size.height - 6 - ((values[i] / maxVal) * (size.height - 12)),
          ),
      ];
      if (pts.length >= 2) {
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].dx, pts[i].dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      for (final pt in pts) {
        canvas.drawCircle(pt, 2.8, Paint()..color = color);
      }
    }

    drawSeries(completed, SupportWorkColors.success);
    drawSeries(pending, SupportWorkColors.warning);
    drawSeries(failed, SupportWorkColors.error);
  }

  @override
  bool shouldRepaint(covariant _MultiLinePainter oldDelegate) =>
      oldDelegate.completed != completed ||
      oldDelegate.pending != pending ||
      oldDelegate.failed != failed;
}

class _SourceLegendChip extends StatelessWidget {
  const _SourceLegendChip({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  final String label;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((count / total) * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.pillBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            '$label: $count ($pct%)',
            style: SupportWorkText.mono(
              fontSize: 10.5,
              color: SupportWorkColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchRow extends StatelessWidget {
  const _WatchRow({
    required this.tx,
    required this.serverNow,
    required this.onTap,
  });

  final SupportTransaction tx;
  final DateTime serverNow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = tx.isOverdue(serverNow)
        ? SupportWorkColors.error
        : transactionStatusLightColor(tx.status);
    return InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.controlBorder,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tx.displayReference} · ${TransactionUi.status(tx.status)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
                  ),
                  Text(
                    '${TransactionUi.kind(tx)} · ${tx.displayUser}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 11.5,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              TransactionUi.money(tx.amount),
              style: SupportWorkText.mono(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tone,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: SupportWorkColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
