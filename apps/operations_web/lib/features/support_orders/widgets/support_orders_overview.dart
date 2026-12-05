import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show formatVnd;

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';
import 'support_orders_hud.dart';

/// Bảng tổng quan biểu đồ tương tác hiển thị bên phải tab Tra cứu đơn
/// khi chưa chọn một vận đơn cụ thể.
class SupportOrdersOverviewPanel extends StatelessWidget {
  const SupportOrdersOverviewPanel({
    required this.orders,
    required this.activeScope,
    required this.onSelectScope,
    required this.onOpenOrder,
    super.key,
  });

  final List<SupportOrder> orders;
  final SupportOrderScope activeScope;
  final ValueChanged<SupportOrderScope> onSelectScope;
  final ValueChanged<SupportOrder> onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final total = orders.length;
    final activeCount = orders
        .where((o) => SupportOrderScope.active.includes(o.status))
        .length;
    final completedCount = orders
        .where((o) => SupportOrderScope.completed.includes(o.status))
        .length;
    final attentionCount = orders
        .where((o) => SupportOrderScope.attention.includes(o.status))
        .length;

    final segments = <_DonutSegment>[
      _DonutSegment(
        scope: SupportOrderScope.active,
        label: 'Đang xử lý',
        count: activeCount,
        tone: ReviewHudColors.amber,
      ),
      _DonutSegment(
        scope: SupportOrderScope.completed,
        label: 'Hoàn tất',
        count: completedCount,
        tone: ReviewHudColors.emerald,
      ),
      _DonutSegment(
        scope: SupportOrderScope.attention,
        label: 'Cần chú ý',
        count: attentionCount,
        tone: ReviewHudColors.red,
      ),
    ];

    final pipeline = <_PipelineStage>[
      _PipelineStage(
        label: 'Chờ xác nhận',
        count: orders
            .where((o) => o.status == 'pending' || o.status == 'confirmed')
            .length,
        tone: ReviewHudColors.amber,
        scope: SupportOrderScope.active,
      ),
      _PipelineStage(
        label: 'Đã phân công / Đang lấy',
        count: orders
            .where((o) => o.status == 'assigned' || o.status == 'picking_up')
            .length,
        tone: ReviewHudColors.blue,
        scope: SupportOrderScope.active,
      ),
      _PipelineStage(
        label: 'Đang giao hàng',
        count: orders.where((o) => o.status == 'delivering').length,
        tone: ReviewHudColors.cyan,
        scope: SupportOrderScope.active,
      ),
      _PipelineStage(
        label: 'Hoàn tất (Giao / Hoàn)',
        count: completedCount,
        tone: ReviewHudColors.emerald,
        scope: SupportOrderScope.completed,
      ),
      _PipelineStage(
        label: 'Tạm giữ / Đang hoàn',
        count: orders
            .where(
              (o) =>
                  o.status == 'risk_hold' ||
                  o.status == 'return_approved' ||
                  o.status == 'returning',
            )
            .length,
        tone: ReviewHudColors.violet,
        scope: SupportOrderScope.attention,
      ),
      _PipelineStage(
        label: 'Đã hủy',
        count: orders.where((o) => o.status == 'cancelled').length,
        tone: ReviewHudColors.red,
        scope: SupportOrderScope.attention,
      ),
    ];

    final sumTotal = orders.fold<int>(
      0,
      (sum, o) => sum + (o.information.totalPrice ?? o.totalPrice.round()),
    );
    final sumFee = orders.fold<int>(
      0,
      (sum, o) => sum + o.information.deliveryFee,
    );
    final sumCod = orders.fold<int>(
      0,
      (sum, o) => sum + (o.information.codCollectionAmount ?? 0),
    );
    final unassignedActive = orders
        .where(
          (o) =>
              SupportOrderScope.active.includes(o.status) &&
              (o.driverId == null || o.driverId!.isEmpty),
        )
        .length;

    final paymentCounts = <String, int>{};
    for (final o in orders) {
      final key = SupportOrderUi.paymentLabel(
        o.information.paymentMethod ?? o.paymentMethod,
      );
      paymentCounts[key] = (paymentCounts[key] ?? 0) + 1;
    }

    final focusOrders = [...orders]
      ..sort((a, b) {
        final aAttn = SupportOrderScope.attention.includes(a.status) ? 0 : 1;
        final bAttn = SupportOrderScope.attention.includes(b.status) ? 0 : 1;
        if (aAttn != bAttn) return aAttn.compareTo(bAttn);
        return b.updatedAt.compareTo(a.updatedAt);
      });
    final quickOrders = focusOrders.take(4).toList();

    return SingleChildScrollView(
      key: const Key('support-orders-overview'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: ReviewHudColors.cyan,
                  boxShadow: [
                    BoxShadow(color: ReviewHudColors.cyan, blurRadius: 8),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TỔNG QUAN PHÂN BỐ VẬN ĐƠN',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: ReviewHudColors.text,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    Text(
                      'Bấm vào biểu đồ hoặc thanh chặng để lọc nhanh danh sách · Bấm một đơn để xem chi tiết',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: ReviewHudColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (activeScope != SupportOrderScope.all)
                TextButton.icon(
                  onPressed: () => onSelectScope(SupportOrderScope.all),
                  icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                  label: Text('Bỏ lọc (${activeScope.label})'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 620;
              final donutCard = _OverviewCard(
                title: 'TỶ LỆ TRẠNG THÁI',
                icon: Icons.donut_large_rounded,
                child: _DonutBreakdown(
                  total: total,
                  segments: segments,
                  activeScope: activeScope,
                  onSelectScope: onSelectScope,
                ),
              );
              final pipelineCard = _OverviewCard(
                title: 'PHỄU CHẶNG GIAO HÀNG',
                icon: Icons.stacked_bar_chart_rounded,
                child: _PipelineBreakdown(
                  total: total,
                  stages: pipeline,
                  onSelectScope: onSelectScope,
                ),
              );
              if (sideBySide) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 10, child: donutCard),
                      const SizedBox(width: 12),
                      Expanded(flex: 11, child: pipelineCard),
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [donutCard, const SizedBox(height: 12), pipelineCard],
              );
            },
          ),
          const SizedBox(height: 12),
          _OverviewCard(
            title: 'TÀI CHÍNH & THANH TOÁN',
            icon: Icons.account_balance_wallet_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _FinanceTile(
                      label: 'Tổng giá trị đơn',
                      value: formatVnd(sumTotal),
                      tone: ReviewHudColors.cyan,
                    ),
                    _FinanceTile(
                      label: 'Tổng phí giao',
                      value: formatVnd(sumFee),
                      tone: ReviewHudColors.emerald,
                    ),
                    _FinanceTile(
                      label: 'Tổng thu hộ COD',
                      value: formatVnd(sumCod),
                      tone: ReviewHudColors.amber,
                    ),
                    _FinanceTile(
                      label: 'Chưa có tài xế',
                      value: '$unassignedActive đơn',
                      tone: unassignedActive > 0
                          ? ReviewHudColors.red
                          : ReviewHudColors.slate,
                    ),
                  ],
                ),
                if (paymentCounts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _PaymentMixBar(total: total, counts: paymentCounts),
                ],
              ],
            ),
          ),
          if (quickOrders.isNotEmpty) ...[
            const SizedBox(height: 12),
            _OverviewCard(
              title: 'LỐI TẮT ĐƠN CẦN CHÚ Ý & MỚI CẬP NHẬT',
              icon: Icons.bolt_rounded,
              child: Column(
                children: [
                  for (var i = 0; i < quickOrders.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        color: ReviewHudColors.borderSubtle,
                      ),
                    _QuickOrderRow(
                      order: quickOrders[i],
                      onTap: () => onOpenOrder(quickOrders[i]),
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
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: ReviewHudColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: ReviewHudColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: ReviewHudColors.cyan),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: ReviewHudColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _DonutSegment {
  const _DonutSegment({
    required this.scope,
    required this.label,
    required this.count,
    required this.tone,
  });

  final SupportOrderScope scope;
  final String label;
  final int count;
  final Color tone;
}

class _DonutBreakdown extends StatelessWidget {
  const _DonutBreakdown({
    required this.total,
    required this.segments,
    required this.activeScope,
    required this.onSelectScope,
  });

  final int total;
  final List<_DonutSegment> segments;
  final SupportOrderScope activeScope;
  final ValueChanged<SupportOrderScope> onSelectScope;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 126,
        height: 126,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size.square(126),
              painter: _HudDonutPainter(total: total, segments: segments),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$total',
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: ReviewHudColors.cyan,
                    shadows: const [
                      Shadow(color: Color(0x6600E5FF), blurRadius: 12),
                    ],
                  ),
                ),
                Text(
                  'VẬN ĐƠN',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 0.8,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final seg in segments) ...[
              _DonutLegendItem(
                segment: seg,
                total: total,
                selected: activeScope == seg.scope,
                onTap: () => onSelectScope(
                  activeScope == seg.scope ? SupportOrderScope.all : seg.scope,
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    ],
  );
}

class _DonutLegendItem extends StatelessWidget {
  const _DonutLegendItem({
    required this.segment,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final _DonutSegment segment;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((segment.count / total) * 100).round();
    return Material(
      color: selected
          ? segment.tone.withValues(alpha: 0.18)
          : ReviewHudColors.surface,
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        key: Key('overview-scope-${segment.scope.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: selected ? segment.tone : ReviewHudColors.borderSubtle,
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
                  boxShadow: [
                    BoxShadow(
                      color: segment.tone.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  segment.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: ReviewHudColors.text,
                    fontSize: 11.5,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Text(
                '${segment.count}',
                style: AppTextStyles.mono.copyWith(
                  color: segment.tone,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 34,
                child: Text(
                  '$pct%',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.mono.copyWith(
                    color: ReviewHudColors.textMuted,
                    fontSize: 11,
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

class _HudDonutPainter extends CustomPainter {
  const _HudDonutPainter({required this.total, required this.segments});

  final int total;
  final List<_DonutSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) / 2) - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = ReviewHudColors.borderSubtle
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(center, radius, track);

    if (total <= 0) return;

    var startAngle = -math.pi / 2;
    const gap = 0.04;
    final nonZero = segments.where((s) => s.count > 0).toList();
    final totalGap = nonZero.length > 1 ? gap * nonZero.length : 0.0;
    final usable = (2 * math.pi) - totalGap;

    for (final seg in nonZero) {
      final sweep = usable * (seg.count / total);
      final glow = Paint()
        ..color = seg.tone.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.butt;
      final paint = Paint()
        ..color = seg.tone
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, glow);
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep + (nonZero.length > 1 ? gap : 0);
    }
  }

  @override
  bool shouldRepaint(covariant _HudDonutPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.segments != segments;
}

class _PipelineStage {
  const _PipelineStage({
    required this.label,
    required this.count,
    required this.tone,
    required this.scope,
  });

  final String label;
  final int count;
  final Color tone;
  final SupportOrderScope scope;
}

class _PipelineBreakdown extends StatelessWidget {
  const _PipelineBreakdown({
    required this.total,
    required this.stages,
    required this.onSelectScope,
  });

  final int total;
  final List<_PipelineStage> stages;
  final ValueChanged<SupportOrderScope> onSelectScope;

  @override
  Widget build(BuildContext context) {
    final maxCount = stages.fold<int>(
      1,
      (peak, s) => s.count > peak ? s.count : peak,
    );
    return Column(
      children: [
        for (final stage in stages)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => onSelectScope(stage.scope),
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            stage.label,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: ReviewHudColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '${stage.count}',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: stage.count > 0
                                ? stage.tone
                                : ReviewHudColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 34,
                          child: Text(
                            total == 0
                                ? '0%'
                                : '${((stage.count / total) * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10.5,
                              color: ReviewHudColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: Container(
                        height: 6,
                        color: ReviewHudColors.surface,
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: stage.count == 0
                              ? 0
                              : (stage.count / maxCount).clamp(0.06, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  stage.tone.withValues(alpha: 0.65),
                                  stage.tone,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FinanceTile extends StatelessWidget {
  const _FinanceTile({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 145),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: ReviewHudColors.surface,
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: tone.withValues(alpha: 0.35)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 10.5,
            letterSpacing: 0,
            color: ReviewHudColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTextStyles.mono.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: tone,
          ),
        ),
      ],
    ),
  );
}

class _PaymentMixBar extends StatelessWidget {
  const _PaymentMixBar({required this.total, required this.counts});

  final int total;
  final Map<String, int> counts;

  static const _palette = [
    ReviewHudColors.cyan,
    ReviewHudColors.emerald,
    ReviewHudColors.amber,
    ReviewHudColors.violet,
    ReviewHudColors.blue,
  ];

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 7,
            child: Row(
              children: [
                for (var i = 0; i < entries.length; i++)
                  Expanded(
                    flex: entries[i].value,
                    child: Container(
                      margin: EdgeInsets.only(
                        right: i == entries.length - 1 ? 0 : 2,
                      ),
                      color: _palette[i % _palette.length],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            for (var i = 0; i < entries.length; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _palette[i % _palette.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${entries[i].key}: ${entries[i].value} (${total == 0 ? 0 : ((entries[i].value / total) * 100).round()}%)',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _QuickOrderRow extends StatelessWidget {
  const _QuickOrderRow({required this.order, required this.onTap});

  final SupportOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = orderStatusHudColor(order.status);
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
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${order.trackingCode} · ${SupportOrderUi.statusLabel(order.status)}',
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
                    '${order.pickupAddress} → ${order.deliveryAddress}',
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
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: ReviewHudColors.cyan,
            ),
          ],
        ),
      ),
    );
  }
}
