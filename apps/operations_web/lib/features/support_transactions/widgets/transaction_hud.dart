import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import 'transaction_status.dart';

Color transactionStatusHudColor(String status) => switch (status) {
  'completed' || 'refunded' => ReviewHudColors.emerald,
  'failed' || 'expired' => ReviewHudColors.red,
  'pending' || 'refund_required' => ReviewHudColors.amber,
  _ => ReviewHudColors.cyan,
};

Color transactionSourceHudColor(String source) => switch (source) {
  'driver' => ReviewHudColors.amber,
  'customer' => ReviewHudColors.cyan,
  'vnpay' => ReviewHudColors.violet,
  _ => ReviewHudColors.blue,
};

/// Thanh tiêu đề Command Center HUD cho tab Giao dịch.
class TransactionHudTopHeader extends StatelessWidget {
  const TransactionHudTopHeader({
    required this.totalAmount,
    required this.completedCount,
    required this.pendingCount,
    required this.failedCount,
    required this.loading,
    required this.onRefresh,
    required this.onFilterStatus,
    super.key,
  });

  final int totalAmount;
  final int completedCount;
  final int pendingCount;
  final int failedCount;
  final bool loading;
  final VoidCallback onRefresh;
  final ValueChanged<String> onFilterStatus;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 1200;
        final refreshBtn = Material(
          color: ReviewHudColors.surface,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            onTap: loading ? null : onRefresh,
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: ReviewHudColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.refresh_rounded,
                    size: 15,
                    color: ReviewHudColors.cyan,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    TransactionStrings.refresh,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                      color: ReviewHudColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        final banner = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compact) const _EnergyWingStripes(reverse: false),
            if (!compact) const SizedBox(width: 8),
            ClipPath(
              clipper: const _TransactionBannerClipper(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x4200AEFF), Color(0xF004122B)],
                  ),
                  border: Border.all(color: ReviewHudColors.borderStrong),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TRUNG TÂM ĐỐI SOÁT GIAO DỊCH',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontSize: compact ? 12.5 : 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: Colors.white,
                        shadows: const [
                          Shadow(color: Color(0xB300E5FF), blurRadius: 16),
                        ],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'FINANCIAL TELEMETRY · NẠP TIỀN, THANH TOÁN & HOÀN TIỀN',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 9.5,
                        letterSpacing: 0.9,
                        fontWeight: FontWeight.w600,
                        color: ReviewHudColors.cyan,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!compact) const SizedBox(width: 8),
            if (!compact) const _EnergyWingStripes(reverse: true),
          ],
        );

        final kpis = Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _TxKpiChip(
              label: 'Tổng tải',
              valueText: TransactionUi.money(totalAmount),
              tone: ReviewHudColors.cyan,
              onTap: () => onFilterStatus('all'),
            ),
            _TxKpiChip(
              label: 'Thành công',
              valueText: '$completedCount',
              tone: ReviewHudColors.emerald,
              onTap: () => onFilterStatus('completed'),
            ),
            _TxKpiChip(
              label: 'Đang chờ',
              valueText: '$pendingCount',
              tone: ReviewHudColors.amber,
              onTap: () => onFilterStatus('pending'),
            ),
            _TxKpiChip(
              label: 'Lỗi / Hết hạn',
              valueText: '$failedCount',
              tone: ReviewHudColors.red,
              onTap: () => onFilterStatus('failed'),
            ),
          ],
        );

        if (compact) {
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [refreshBtn, banner, kpis],
          );
        }

        return Row(
          children: [
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: refreshBtn),
            ),
            const SizedBox(width: 8),
            Flexible(flex: 0, child: banner),
            const SizedBox(width: 8),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: kpis),
            ),
          ],
        );
      },
    ),
  );
}

/// Dòng giao dịch trong hàng đợi Dark HUD.
class TransactionHudRow extends StatelessWidget {
  const TransactionHudRow({
    required this.transaction,
    required this.serverNow,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final SupportTransaction transaction;
  final DateTime serverNow;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    final statusTone = transactionStatusHudColor(tx.status);
    final sourceTone = transactionSourceHudColor(tx.source);
    final overdue = tx.isOverdue(serverNow);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: selected
            ? const Color(0x2800E5FF)
            : overdue
            ? ReviewHudColors.amber.withValues(alpha: 0.08)
            : ReviewHudColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected
                    ? ReviewHudColors.cyan
                    : overdue
                    ? ReviewHudColors.amber.withValues(alpha: 0.5)
                    : ReviewHudColors.borderSubtle,
                width: selected ? 1.3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.displayReference,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: ReviewHudColors.cyan,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            TransactionUi.kind(tx),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 11.5,
                              color: ReviewHudColors.text,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            TransactionUi.money(tx.amount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: statusTone,
                            ),
                          ),
                          const SizedBox(height: 4),
                          TransactionStatus(tx.status),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: sourceTone.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: sourceTone.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        TransactionUi.source(tx.source),
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                          color: sourceTone,
                        ),
                      ),
                    ),
                    if (tx.trackingCode != null)
                      Text(
                        tx.trackingCode!,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10.5,
                          color: ReviewHudColors.blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (overdue)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: ReviewHudColors.red.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                            color: ReviewHudColors.red.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          'Quá hạn chờ',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                            color: ReviewHudColors.red,
                          ),
                        ),
                      ),
                    Text(
                      tx.displayUser,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 11,
                        color: ReviewHudColors.textSecondary,
                      ),
                    ),
                    Text(
                      TransactionUi.date(tx.createdAt),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                        color: ReviewHudColors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút chọn dropdown phong cách Dark HUD cho nhóm/trạng thái/ngày giao dịch.
class TransactionHudMenu<T> extends StatelessWidget {
  const TransactionHudMenu({
    required this.tooltip,
    required this.value,
    required this.choices,
    required this.onSelected,
    this.icon,
    super.key,
  });

  final String tooltip;
  final T value;
  final Map<T, String> choices;
  final ValueChanged<T> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      color: isDark ? ReviewHudColors.surfaceStrong : null,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final entry in choices.entries)
          PopupMenuItem<T>(
            value: entry.key,
            child: Text(
              entry.value,
              style: AppTextStyles.labelMedium.copyWith(
                color: entry.key == value
                    ? (isDark ? ReviewHudColors.cyan : AppColors.accent)
                    : (isDark ? ReviewHudColors.text : null),
              ),
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0x1E00E5FF) : AppColors.bgCard,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: isDark ? ReviewHudColors.borderStrong : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isDark ? ReviewHudColors.cyan : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                choices[value] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: isDark ? ReviewHudColors.cyan : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: isDark ? ReviewHudColors.cyan : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _TxKpiChip extends StatelessWidget {
  const _TxKpiChip({
    required this.label,
    required this.valueText,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: tone.withValues(alpha: 0.12),
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: tone.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                valueText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: tone,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                  color: ReviewHudColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TransactionBannerClipper extends CustomClipper<Path> {
  const _TransactionBannerClipper();

  @override
  Path getClip(Size size) {
    const cut = 16.0;
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width - cut, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(cut, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
  }

  @override
  bool shouldReclip(covariant _TransactionBannerClipper oldClipper) => false;
}

class _EnergyWingStripes extends StatelessWidget {
  const _EnergyWingStripes({required this.reverse});

  final bool reverse;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 14,
    child: CustomPaint(painter: _WingStripePainter(reverse: reverse)),
  );
}

class _WingStripePainter extends CustomPainter {
  const _WingStripePainter({required this.reverse});

  final bool reverse;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 5;
    for (var i = 0; i < count; i++) {
      final frac = reverse ? (count - 1 - i) / count : i / count;
      final alpha = 0.25 + frac * 0.7;
      final x = i * 8.5 + 2;
      final skew = reverse ? -5.0 : 5.0;
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + 4.5, size.height)
        ..lineTo(x + 4.5 + skew, 0)
        ..lineTo(x + skew, 0)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = ReviewHudColors.cyan.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WingStripePainter oldDelegate) =>
      oldDelegate.reverse != reverse;
}
