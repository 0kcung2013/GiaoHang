import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/customer_wallet.dart';
import '../../../../../core/utils/money_formatter.dart';
import 'customer_wallet_history_sheet.dart';
import 'customer_wallet_withdraw_sheet.dart';

class CustomerWalletSurface extends StatelessWidget {
  const CustomerWalletSurface({
    super.key,
    required this.summary,
    required this.transactions,
  });

  final CustomerWalletSummary summary;
  final List<CustomerWalletTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          'Ví khách hàng, số dư khả dụng '
          '${formatVnd(summary.availableBalance)}',
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: SoftMinimalismColors.surface,
          borderRadius: SoftMinimalismRadius.card,
          border: Border.all(color: SoftMinimalismColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _BalancePanel(summary: summary),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  _LatestTransaction(transaction: transactions.firstOrNull),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _WalletActionButton(
                          icon: Icons.receipt_long_rounded,
                          label: 'Lịch sử',
                          onPressed: () => showCustomerWalletHistorySheet(
                            context,
                            summary: summary,
                            transactions: transactions,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _WalletActionButton(
                          icon: Icons.north_east_rounded,
                          label: 'Rút tiền',
                          filled: true,
                          onPressed: summary.availableBalance > 0
                              ? () => _openWithdrawSheet(context)
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWithdrawSheet(BuildContext context) async {
    await showCustomerWalletWithdrawSheet(
      context,
      availableBalance: summary.availableBalance,
    );
  }
}

class _BalancePanel extends StatelessWidget {
  const _BalancePanel({required this.summary});

  final CustomerWalletSummary summary;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('customer_wallet_balance_panel'),
    decoration: const BoxDecoration(color: SoftMinimalismColors.surface),
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.xl,
      AppSpacing.xl,
      AppSpacing.xl,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 22,
              color: SoftMinimalismColors.accentInk,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'VÍ GIAO HÀNG',
                style: AppTextStyles.labelMedium.copyWith(
                  color: SoftMinimalismColors.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Số dư khả dụng',
          style: AppTextStyles.bodySmall.copyWith(
            color: SoftMinimalismColors.muted,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          formatVnd(summary.availableBalance),
          style: AppTextStyles.displayLarge.copyWith(
            color: SoftMinimalismColors.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: SoftMinimalismColors.tint,
            borderRadius: AppRadius.lg,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Đã nhận ${formatVnd(summary.totalReceived)}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: SoftMinimalismColors.ink,
                ),
              ),
              Text(
                'COD quyết toán',
                style: AppTextStyles.labelSmall.copyWith(
                  color: SoftMinimalismColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LatestTransaction extends StatelessWidget {
  const _LatestTransaction({required this.transaction});

  final CustomerWalletTransaction? transaction;

  @override
  Widget build(BuildContext context) {
    final item = transaction;
    final delta = item?.availableDelta ?? 0;
    final positive = delta >= 0;
    final color = item == null
        ? SoftMinimalismColors.muted
        : positive
        ? AppColors.success
        : AppColors.error;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: AppRadius.md,
          ),
          child: Icon(
            item == null
                ? Icons.receipt_long_outlined
                : positive
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color: color,
            size: 19,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item?.label ?? 'Chưa có giao dịch',
                style: AppTextStyles.labelMedium.copyWith(
                  color: SoftMinimalismColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                item == null ? 'Lịch sử sẽ xuất hiện tại đây' : 'Gần nhất',
                style: AppTextStyles.bodySmall.copyWith(
                  color: SoftMinimalismColors.muted,
                ),
              ),
            ],
          ),
        ),
        if (item != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${positive ? '+' : '-'}${formatVnd(delta.abs())}',
            style: AppTextStyles.labelMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ],
    );
  }
}

class _WalletActionButton extends StatelessWidget {
  const _WalletActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: AppRadius.full);
    return SizedBox(
      height: 50,
      child: filled
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
              style: FilledButton.styleFrom(
                backgroundColor: SoftMinimalismColors.accent,
                disabledBackgroundColor: SoftMinimalismColors.outline,
                foregroundColor: SoftMinimalismColors.ink,
                disabledForegroundColor: SoftMinimalismColors.muted,
                textStyle: AppTextStyles.labelMedium,
                shape: shape,
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: SoftMinimalismColors.ink,
                backgroundColor: SoftMinimalismColors.tint,
                side: BorderSide.none,
                textStyle: AppTextStyles.labelMedium,
                shape: shape,
              ),
            ),
    );
  }
}
