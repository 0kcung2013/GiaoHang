import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/driver_wallet.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/platform_fee_strings.dart';
import '../../widgets/driver_stitch_card.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_finance_strings.dart';

class WalletBalanceHero extends StatelessWidget {
  const WalletBalanceHero({
    super.key,
    required this.summary,
    required this.onTopUp,
    this.onWithdraw,
  });
  final DriverWalletSummary summary;
  final VoidCallback onTopUp;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DriverStitchCard(
        key: const ValueKey('driver_wallet_balance_card'),
        radius: DriverStitchStyle.cardRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 14,
                  backgroundColor: DriverColors.accentLight,
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: DriverStitchStyle.accentInk,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    DriverFinanceStrings.available,
                    style: DriverStitchStyle.value.copyWith(
                      color: DriverStitchStyle.secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatVnd(summary.availableBalance),
                style: AppTextStyles.displayMedium.copyWith(
                  color: DriverStitchStyle.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: DriverStitchStyle.tintLow,
                borderRadius: DriverRadius.full,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_clock_outlined,
                    size: 20,
                    color: DriverStitchStyle.secondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      DriverFinanceStrings.held,
                      style: DriverStitchStyle.value.copyWith(
                        color: DriverStitchStyle.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatVnd(summary.heldBalance),
                        textAlign: TextAlign.end,
                        style: DriverStitchStyle.value,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (summary.availableBalance < 0) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                PlatformFeeText.debt,
                style: DriverStitchStyle.small.copyWith(
                  color: DriverColors.error,
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xl2),
      LayoutBuilder(
        builder: (context, constraints) {
          final topUp = Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onTopUp,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                  label: const Text(
                    DriverFinanceStrings.topUp,
                    textAlign: TextAlign.center,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverStitchStyle.accent,
                    foregroundColor: DriverStitchStyle.foreground,
                    minimumSize: const Size(48, 56),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: DriverRadius.full,
                    ),
                    textStyle: DriverStitchStyle.value.copyWith(fontSize: 15),
                  ),
                ),
              ),
              Positioned(
                top: -8,
                right: 12,
                child: ExcludeSemantics(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: const BoxDecoration(
                      color: DriverStitchStyle.foreground,
                      borderRadius: DriverRadius.full,
                    ),
                    child: Text(
                      DriverFinanceStrings.viaPayos,
                      style: DriverStitchStyle.caption.copyWith(
                        color: DriverColors.bgCard,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
          final withdraw = OutlinedButton.icon(
            onPressed: onWithdraw,
            icon: Icon(
              onWithdraw == null
                  ? Icons.lock_outline_rounded
                  : Icons.account_balance_outlined,
              size: 20,
            ),
            label: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  DriverFinanceStrings.withdraw,
                  textAlign: TextAlign.center,
                ),
                Text(
                  onWithdraw == null
                      ? DriverFinanceStrings.unsupported
                      : DriverFinanceStrings.demo,
                  style: DriverStitchStyle.caption,
                ),
              ],
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: DriverStitchStyle.secondary,
              disabledForegroundColor: DriverStitchStyle.secondary,
              backgroundColor: DriverStitchStyle.tintLow,
              side: BorderSide.none,
              minimumSize: const Size(48, 56),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: const RoundedRectangleBorder(
                borderRadius: DriverRadius.full,
              ),
              textStyle: DriverStitchStyle.value,
            ),
          );
          if (constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(14) > 18) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [topUp, const SizedBox(height: 12), withdraw],
            );
          }
          return Row(
            children: [
              Expanded(child: topUp),
              const SizedBox(width: 12),
              Expanded(child: withdraw),
            ],
          );
        },
      ),
    ],
  );
}
