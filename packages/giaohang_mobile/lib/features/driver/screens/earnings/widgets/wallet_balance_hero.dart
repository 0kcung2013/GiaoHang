import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/driver_wallet.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/platform_fee_strings.dart';

class WalletBalanceHero extends StatelessWidget {
  const WalletBalanceHero({
    super.key,
    required this.summary,
    required this.onTopUp,
    this.onWithdraw,
  });

  static const _balanceLabel = 'Số dư khả dụng';
  static const _topUpLabel = 'Nạp tiền';
  static const _withdrawLabel = 'Rút tiền';

  final DriverWalletSummary summary;
  final VoidCallback onTopUp;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    final topUp = FilledButton.icon(
      onPressed: onTopUp,
      icon: const Icon(Icons.add_card_rounded, size: 18),
      label: const Text(_topUpLabel, textAlign: TextAlign.center),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
        textStyle: AppTextStyles.labelMedium,
      ),
    );
    final withdraw = OutlinedButton.icon(
      onPressed: onWithdraw,
      icon: const Icon(Icons.account_balance_rounded, size: 18),
      label: const Text(_withdrawLabel, textAlign: TextAlign.center),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textOnDark,
        disabledForegroundColor: AppColors.textMuted,
        side: BorderSide(color: AppColors.textOnDark.withValues(alpha: 0.3)),
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
        textStyle: AppTextStyles.labelMedium,
      ),
    );

    return Container(
      key: const ValueKey('driver_wallet_balance_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppColors.textOnDark,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _balanceLabel,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textOnDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatVnd(summary.availableBalance),
              maxLines: 1,
              style: AppTextStyles.displayLarge.copyWith(
                color: AppColors.textOnDark,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Giữ ${formatVnd(summary.heldBalance)}',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textOnDark,
            ),
          ),
          if (summary.availableBalance < 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              PlatformFeeText.debt,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final labelSize = MediaQuery.textScalerOf(context).scale(13);
              if (constraints.maxWidth < labelSize * 15) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    topUp,
                    const SizedBox(height: AppSpacing.sm),
                    withdraw,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: topUp),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: withdraw),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
