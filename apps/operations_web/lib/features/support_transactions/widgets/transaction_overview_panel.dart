import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import 'transaction_hud.dart';
import 'transaction_scifi_charts.dart';

/// Bảng điều khiển tổng quan dòng tiền phong cách Sci-Fi Financial Command Center
/// hiển thị ở cột phải desktop khi chưa chọn một giao dịch cụ thể.
/// Toàn bộ số liệu, bộ đếm LED, quả cầu cảnh báo và các biểu đồ đều tính từ dữ liệu thật.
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
        tone: TxSciFiColors.cyan,
      ),
      _TxSegment(
        statusKey: 'pending',
        label: 'Đang chờ / Cần hoàn',
        count: pending.length,
        tone: TxSciFiColors.pink,
      ),
      _TxSegment(
        statusKey: 'failed',
        label: 'Thất bại / Hết hạn',
        count: failed.length,
        tone: TxSciFiColors.blue,
      ),
    ];

    // Gom nhóm theo loại & nguồn giao dịch cho biểu đồ cột đứng 3 màu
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
      TxSciFiColors.pink,
      TxSciFiColors.cyan,
      TxSciFiColors.blue,
      TxSciFiColors.emerald,
      TxSciFiColors.amber,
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

    // Gom chuỗi thời gian thật theo ngày (hoặc theo giờ nếu tất cả nằm trong 1 ngày)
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
          // 1. Khối Hero Sci-Fi: Bộ đếm số LED + Thanh 3 giá trị + Quả cầu 3D & 2 đồng hồ chia vạch
          SciFiFramePanel(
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
                      foregroundColor: TxSciFiColors.pink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      textStyle: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                      ),
                    ),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DigitalFlipAmountCounter(
                  totalAmount: sumAll,
                  pendingAmount: sumPending,
                  completedAmount: sumCompleted,
                  failedAmount: sumFailed,
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wideHero = constraints.maxWidth >= 500;
                    final gaugeLeft = SegmentedTickGauge(
                      valueText: '$total',
                      label: 'Tổng giao dịch',
                      ratio: total == 0 ? 0.0 : 1.0,
                      color: TxSciFiColors.cyan,
                    );
                    final gaugeRight = SegmentedTickGauge(
                      valueText: '${(successRate * 100).round()}%',
                      label: 'Tỷ lệ thành công',
                      ratio: successRate,
                      color: TxSciFiColors.pink,
                    );
                    final sphere = HolographicAlertSphere(
                      alertCount: alertItems.length,
                      overdueCount: overdue.length,
                      topAlertTx: topAlertTx,
                      onTapAlert: topAlertTx == null
                          ? null
                          : () => onOpenTransaction(topAlertTx),
                    );
                    if (!wideHero) {
                      return Column(
                        children: [
                          sphere,
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [gaugeLeft, gaugeRight],
                          ),
                        ],
                      );
                    }
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [gaugeLeft, sphere, gaugeRight],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Hàng biểu đồ phân tích trạng thái (Donut + Sparkline KPI) & Cơ cấu cột đứng
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 640;
              final statusWidth = twoCols
                  ? (constraints.maxWidth - 12) * (11 / 21) - 24
                  : constraints.maxWidth - 24;
              final statusPanel = SciFiFramePanel(
                title: 'TỶ LỆ TRẠNG THÁI GIAO DỊCH',
                child: _StatusDonutAndSparklines(
                  total: total,
                  segments: segments,
                  activeStatus: activeStatus,
                  sideBySide: statusWidth >= 300,
                  onSelectStatus: onSelectStatus,
                ),
              );
              final structurePanel = SciFiFramePanel(
                title: 'CƠ CẤU THEO LOẠI & NGUỒN',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SciFiGroupedBarChart(items: barItems),
                    if (sourceBuckets.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: TxSciFiColors.border),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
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

          // 3. Hàng biểu đồ xu hướng dòng tiền (Sóng diện tích hồng + Đa đường neon)
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 600;
              final wavePanel = SciFiFramePanel(
                title: 'XU HƯỚNG GIÁ TRỊ GIAO DỊCH',
                child: SciFiAreaWaveChart(
                  labels: timeSeries.labels,
                  values: timeSeries.totals,
                  color: TxSciFiColors.pink,
                ),
              );
              final comparePanel = SciFiFramePanel(
                title: 'SO SÁNH THEO TRẠNG THÁI',
                child: SciFiMultiLineChart(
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
                children: [wavePanel, const SizedBox(height: 12), comparePanel],
              );
            },
          ),

          // 4. Dải cuối: Danh sách giao dịch cần chú ý & đối soát nhanh
          if (topWatch.isNotEmpty) ...[
            const SizedBox(height: 12),
            SciFiFramePanel(
              title: 'GIAO DỊCH CẦN CHÚ Ý & MỚI NHẤT',
              child: Column(
                children: [
                  for (var i = 0; i < topWatch.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        color: ReviewHudColors.borderSubtle,
                      ),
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
  });

  final String statusKey;
  final String label;
  final int count;
  final Color tone;
}

class _StatusDonutAndSparklines extends StatelessWidget {
  const _StatusDonutAndSparklines({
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
            painter: _SciFiDonutPainter(total: total, segments: segments),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$total',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: TxSciFiColors.cyan,
                  shadows: const [
                    Shadow(color: Color(0x8800E5FF), blurRadius: 10),
                  ],
                ),
              ),
              Text(
                'ĐÃ TẢI',
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 9,
                  letterSpacing: 0.8,
                  color: ReviewHudColors.textMuted,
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
          _SparklineStatusRow(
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
        const SizedBox(width: 12),
        Expanded(child: rows),
      ],
    );
  }
}

class _SparklineStatusRow extends StatelessWidget {
  const _SparklineStatusRow({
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
      color: selected
          ? segment.tone.withValues(alpha: 0.2)
          : TxSciFiColors.cardBg,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        key: Key('overview-tx-status-${segment.statusKey}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: selected
                  ? segment.tone
                  : TxSciFiColors.border.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: segment.tone,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: segment.tone.withValues(alpha: 0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      segment.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: ReviewHudColors.text,
                        fontSize: 10.5,
                        letterSpacing: 0,
                      ),
                    ),
                    Text(
                      '${segment.count} GD · $pct%',
                      style: AppTextStyles.mono.copyWith(
                        color: segment.tone,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              MiniSparkBar(color: segment.tone, ratio: ratio),
            ],
          ),
        ),
      ),
    );
  }
}

class _SciFiDonutPainter extends CustomPainter {
  const _SciFiDonutPainter({required this.total, required this.segments});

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
        ..color = TxSciFiColors.border.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13,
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
          ..color = seg.tone.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 17,
      );
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = seg.tone
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12,
      );
      startAngle += sweep + (nonZero.length > 1 ? gap : 0);
    }
  }

  @override
  bool shouldRepaint(covariant _SciFiDonutPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.segments != segments;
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: color.withValues(alpha: 0.45)),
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
            style: AppTextStyles.mono.copyWith(
              fontSize: 10,
              color: ReviewHudColors.text,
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
        ? TxSciFiColors.pink
        : transactionStatusHudColor(tx.status);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: tone,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: tone, blurRadius: 6)],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tx.displayReference} · ${TransactionUi.status(tx.status)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: ReviewHudColors.text,
                    ),
                  ),
                  Text(
                    '${TransactionUi.kind(tx)} · ${tx.displayUser}',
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
            const SizedBox(width: 8),
            Text(
              TransactionUi.money(tx.amount),
              style: AppTextStyles.mono.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: tone,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: TxSciFiColors.cyan,
            ),
          ],
        ),
      ),
    );
  }
}
