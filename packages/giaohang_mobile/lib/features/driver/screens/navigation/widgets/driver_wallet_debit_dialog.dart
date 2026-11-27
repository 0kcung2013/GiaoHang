import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../finance/widgets/driver_goods_deposit_panel.dart';
import '../../../../../core/utils/money_formatter.dart';

Future<void> showDriverWalletDebitDialog({
  required BuildContext context,
  required int debitedAmount,
  required int? availableBalance,
  bool isGoodsDeposit = false,
}) {
  final balanceLabel = availableBalance == null
      ? 'Đang cập nhật'
      : formatVnd(availableBalance);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppSpacing.xl2),
      child: Semantics(
        liveRegion: true,
        label:
            'Đã trừ ${formatVnd(debitedAmount)}. '
            'Số dư khả dụng $balanceLabel.',
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(AppSpacing.xl2),
          decoration: BoxDecoration(
            color: DriverColors.bgCard,
            borderRadius: DriverRadius.xl2,
            border: Border.all(color: DriverColors.border),
            boxShadow: AppShadow.elevated,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: DriverColors.accentLight,
                    borderRadius: DriverRadius.xl,
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: DriverColors.accent,
                    size: 32,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  isGoodsDeposit
                      ? DriverGoodsDepositText.holdConfirmed
                      : 'ĐÃ ỨNG TIỀN HÀNG',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: DriverColors.textSecondary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '−${formatVnd(debitedAmount)}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.displayMedium.copyWith(
                    color: DriverColors.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isGoodsDeposit) ...[
                  Text(
                    DriverGoodsDepositText.heldHint,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: DriverColors.bgLight,
                    borderRadius: DriverRadius.lg,
                    border: Border.all(color: DriverColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Số dư khả dụng',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: DriverColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        balanceLabel,
                        style: AppTextStyles.headingMedium.copyWith(
                          color: DriverColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: DriverColors.accent,
                      foregroundColor: DriverColors.textOnAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: DriverRadius.full,
                      ),
                    ),
                    child: Text(
                      'Tiếp tục giao hàng',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: DriverColors.textOnAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
