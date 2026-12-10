import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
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

Color transactionStatusLightColor(String status) => switch (status) {
  'completed' || 'refunded' => SupportWorkColors.success,
  'failed' || 'expired' => SupportWorkColors.error,
  'pending' || 'refund_required' => SupportWorkColors.warning,
  _ => SupportWorkColors.cyan,
};

({Color fg, Color bg, Color border}) transactionStatusLightTone(
  String status,
) => switch (status) {
  'completed' || 'refunded' => (
    fg: SupportWorkColors.success,
    bg: SupportWorkColors.successSoft,
    border: SupportWorkColors.successBorder,
  ),
  'failed' || 'expired' => (
    fg: SupportWorkColors.error,
    bg: SupportWorkColors.errorSoft,
    border: SupportWorkColors.errorBorder,
  ),
  'pending' || 'refund_required' => (
    fg: SupportWorkColors.warning,
    bg: SupportWorkColors.warningSoft,
    border: SupportWorkColors.warningBorder,
  ),
  _ => (
    fg: SupportWorkColors.cyan,
    bg: SupportWorkColors.cyanSoft,
    border: SupportWorkColors.cyanBorder,
  ),
};

({Color fg, Color bg, Color border}) transactionSourceLightTone(
  String source,
) => switch (source) {
  'driver' => (
    fg: SupportWorkColors.warning,
    bg: SupportWorkColors.warningSoft,
    border: SupportWorkColors.warningBorder,
  ),
  'customer' => (
    fg: SupportWorkColors.cyan,
    bg: SupportWorkColors.cyanSoft,
    border: SupportWorkColors.cyanBorder,
  ),
  'vnpay' => (
    fg: const Color(0xFF7C3AED),
    bg: const Color(0xFFF3E8FF),
    border: const Color(0xFFD8B4FE),
  ),
  _ => (
    fg: const Color(0xFF2563EB),
    bg: const Color(0xFFDBEAFE),
    border: const Color(0xFF93C5FD),
  ),
};

/// Thanh tiêu đề cho tab Giao dịch (hỗ trợ Light Operations cho CSKH và Dark HUD cho Admin).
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) {
      return _buildLightHeader(context);
    }
    return Padding(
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: refreshBtn,
                ),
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

  Widget _buildLightHeader(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 1120;
          final titleBlock = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: SupportWorkColors.cyanSoft,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.cyanBorder),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: SupportWorkColors.cyan,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TRUNG TÂM ĐỐI SOÁT GIAO DỊCH',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    Text(
                      'Nạp tiền, thanh toán đơn và đối soát hoàn tiền',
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
            ],
          );

          final refreshBtn = OutlinedButton.icon(
            onPressed: loading ? null : onRefresh,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              foregroundColor: SupportWorkColors.text,
              side: const BorderSide(color: SupportWorkColors.borderStrong),
              shape: const RoundedRectangleBorder(
                borderRadius: SupportWorkRadius.controlBorder,
              ),
            ),
            icon: const Icon(
              Icons.refresh_rounded,
              size: 15,
              color: SupportWorkColors.cyan,
            ),
            label: Text(
              TransactionStrings.refresh,
              style: SupportWorkText.sans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.text,
              ),
            ),
          );

          final kpis = Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _LightTxKpiChip(
                label: 'Tổng tải',
                valueText: TransactionUi.money(totalAmount),
                fg: SupportWorkColors.cyan,
                bg: SupportWorkColors.cyanSoft,
                border: SupportWorkColors.cyanBorder,
                onTap: () => onFilterStatus('all'),
              ),
              _LightTxKpiChip(
                label: 'Thành công',
                valueText: '$completedCount',
                fg: SupportWorkColors.success,
                bg: SupportWorkColors.successSoft,
                border: SupportWorkColors.successBorder,
                onTap: () => onFilterStatus('completed'),
              ),
              _LightTxKpiChip(
                label: 'Đang chờ',
                valueText: '$pendingCount',
                fg: SupportWorkColors.warning,
                bg: SupportWorkColors.warningSoft,
                border: SupportWorkColors.warningBorder,
                onTap: () => onFilterStatus('pending'),
              ),
              _LightTxKpiChip(
                label: 'Lỗi / Hết hạn',
                valueText: '$failedCount',
                fg: SupportWorkColors.error,
                bg: SupportWorkColors.errorSoft,
                border: SupportWorkColors.errorBorder,
                onTap: () => onFilterStatus('failed'),
              ),
              refreshBtn,
            ],
          );

          if (compact) {
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [titleBlock, kpis],
            );
          }

          return Row(
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 12),
              kpis,
            ],
          );
        },
      ),
    ),
  );
}

/// Dòng giao dịch trong hàng đợi (Light Operations cho CSKH, Dark HUD nếu dark).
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overdue = tx.isOverdue(serverNow);

    if (!isDark) {
      final statusTone = transactionStatusLightColor(tx.status);
      final sourceStyle = transactionSourceLightTone(tx.source);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Material(
          color: selected
              ? SupportWorkColors.selectedRow
              : overdue
              ? SupportWorkColors.warningSoft.withValues(alpha: 0.45)
              : SupportWorkColors.panel,
          borderRadius: SupportWorkRadius.controlBorder,
          child: InkWell(
            onTap: onTap,
            hoverColor: selected
                ? SupportWorkColors.selectedRow
                : SupportWorkColors.panelElevated,
            borderRadius: SupportWorkRadius.controlBorder,
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(
                  color: selected
                      ? SupportWorkColors.cyan
                      : overdue
                      ? SupportWorkColors.warningBorder
                      : SupportWorkColors.border,
                  width: selected ? 1.4 : 1,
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
                              style: SupportWorkText.mono(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: SupportWorkColors.cyan,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              TransactionUi.kind(tx),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SupportWorkText.sans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SupportWorkColors.text,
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
                              style: SupportWorkText.mono(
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
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: sourceStyle.bg,
                          borderRadius: SupportWorkRadius.pillBorder,
                          border: Border.all(color: sourceStyle.border),
                        ),
                        child: Text(
                          TransactionUi.source(tx.source),
                          style: SupportWorkText.sans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: sourceStyle.fg,
                          ),
                        ),
                      ),
                      if (tx.trackingCode != null)
                        Text(
                          tx.trackingCode!,
                          style: SupportWorkText.mono(
                            fontSize: 11,
                            color: SupportWorkColors.cyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (overdue)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: SupportWorkColors.errorSoft,
                            borderRadius: SupportWorkRadius.pillBorder,
                            border: Border.all(
                              color: SupportWorkColors.errorBorder,
                            ),
                          ),
                          child: Text(
                            'Quá hạn chờ',
                            style: SupportWorkText.sans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: SupportWorkColors.error,
                            ),
                          ),
                        ),
                      Text(
                        tx.displayUser,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          fontSize: 11.5,
                          color: SupportWorkColors.textSecondary,
                        ),
                      ),
                      Text(
                        TransactionUi.date(tx.createdAt),
                        style: SupportWorkText.mono(
                          fontSize: 10.5,
                          color: SupportWorkColors.textMuted,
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

    final statusTone = transactionStatusHudColor(tx.status);
    final sourceTone = transactionSourceHudColor(tx.source);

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

/// Nút chọn dropdown cho nhóm/trạng thái/ngày giao dịch (Light Operations hoặc Dark HUD).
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
      color: isDark ? ReviewHudColors.surfaceStrong : SupportWorkColors.panel,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final entry in choices.entries)
          PopupMenuItem<T>(
            value: entry.key,
            child: Text(
              entry.value,
              style: isDark
                  ? AppTextStyles.labelMedium.copyWith(
                      color: entry.key == value
                          ? ReviewHudColors.cyan
                          : ReviewHudColors.text,
                    )
                  : SupportWorkText.sans(
                      fontSize: 13,
                      fontWeight: entry.key == value
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: entry.key == value
                          ? SupportWorkColors.cyan
                          : SupportWorkColors.text,
                    ),
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0x1E00E5FF) : SupportWorkColors.panel,
          borderRadius: isDark
              ? BorderRadius.circular(5)
              : SupportWorkRadius.controlBorder,
          border: Border.all(
            color: isDark
                ? ReviewHudColors.borderStrong
                : SupportWorkColors.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isDark
                    ? ReviewHudColors.cyan
                    : SupportWorkColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                choices[value] ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isDark
                    ? AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        color: ReviewHudColors.cyan,
                      )
                    : SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.text,
                      ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: isDark
                  ? ReviewHudColors.cyan
                  : SupportWorkColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _LightTxKpiChip extends StatelessWidget {
  const _LightTxKpiChip({
    required this.label,
    required this.valueText,
    required this.fg,
    required this.bg,
    required this.border,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final Color fg;
  final Color bg;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: bg,
    borderRadius: SupportWorkRadius.controlBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.controlBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                valueText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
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
