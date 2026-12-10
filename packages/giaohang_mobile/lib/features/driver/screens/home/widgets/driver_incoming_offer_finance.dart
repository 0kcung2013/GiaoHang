import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/platform_fee_strings.dart';
import '../driver_home_strings.dart';

/// COD và khoản giữ ví lấy từ snapshot tài chính, tách khỏi thu nhập.
class DriverIncomingOfferFinance extends StatelessWidget {
  const DriverIncomingOfferFinance({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: const BoxDecoration(
      color: DriverColors.bgLight,
      borderRadius: DriverRadius.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FinanceRow(
          icon: Icons.payments_outlined,
          label: order.codCollectionAmount > 0
              ? DriverHomeStrings.incomingOfferCod
              : DriverHomeStrings.incomingOfferNoCod,
          amount: order.codCollectionAmount > 0
              ? formatVnd(order.codCollectionAmount)
              : null,
        ),
        if (order.driverAdvanceAmount > 0) ...[
          const SizedBox(height: AppSpacing.md),
          _FinanceRow(
            icon: Icons.account_balance_wallet_outlined,
            label: DriverHomeStrings.incomingOfferWalletHold,
            amount: formatVnd(order.driverAdvanceAmount),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _FinanceRow(
          icon: Icons.percent_rounded,
          label: PlatformFeeText.fee,
          amount: formatVnd(order.platformFeeAmount),
        ),
        if (order.weatherSupportAmount > 0) ...[
          const SizedBox(height: AppSpacing.md),
          _FinanceRow(
            icon: Icons.account_balance_wallet_outlined,
            label: PlatformFeeText.netIncome,
            amount: formatVnd(order.netDriverIncome),
          ),
          const SizedBox(height: AppSpacing.md),
          _FinanceRow(
            icon: Icons.cloud_outlined,
            label: order.weatherSupport!.condition.supportLabel,
            amount: '+${formatVnd(order.weatherSupportAmount)}',
          ),
        ],
      ],
    ),
  );
}

class _FinanceRow extends StatelessWidget {
  const _FinanceRow({required this.icon, required this.label, this.amount});

  final IconData icon;
  final String label;
  final String? amount;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: DriverColors.primary),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: DriverColors.textSecondary,
              ),
            ),
            if (amount != null)
              Text(
                amount!,
                style: AppTextStyles.labelLarge.copyWith(
                  color: DriverColors.primary,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
