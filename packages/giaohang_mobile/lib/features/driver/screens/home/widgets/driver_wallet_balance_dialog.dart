import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../widgets/driver_stitch_style.dart';
import '../../widgets/driver_ui_tokens.dart';
import '../driver_home_strings.dart';

enum DriverWalletBalanceAction { continueOnline, topUp }

Future<DriverWalletBalanceAction?> showDriverWalletBalanceDialog(
  BuildContext context, {
  required int availableBalance,
}) {
  return showDialog<DriverWalletBalanceAction>(
    context: context,
    barrierColor: DriverColors.primary.withValues(alpha: 0.52),
    barrierDismissible: true,
    barrierLabel: DriverHomeStrings.walletCloseAction,
    builder: (_) =>
        DriverWalletBalanceDialog(availableBalance: availableBalance),
  );
}

class DriverWalletBalanceDialog extends StatelessWidget {
  const DriverWalletBalanceDialog({super.key, required this.availableBalance});

  final int availableBalance;

  @override
  Widget build(BuildContext context) {
    final isEmpty = availableBalance <= 0;
    final detail = isEmpty
        ? DriverHomeStrings.walletEmptyWarning
        : DriverHomeStrings.walletOfferHint;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenH,
        vertical: AppSpacing.xl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Semantics(
            namesRoute: true,
            label:
                '${DriverHomeStrings.walletBalanceLabel} ${formatVnd(availableBalance)}',
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl2),
              decoration: BoxDecoration(
                color: DriverColors.bgCard,
                borderRadius: DriverRadius.xl2,
                border: Border.all(color: SoftMinimalismColors.outline),
                boxShadow: AppShadow.elevated,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _OnlineBadge(),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    DriverHomeStrings.onlineWalletTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headingMedium.copyWith(
                      color: DriverColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _BalancePanel(
                    availableBalance: availableBalance,
                    isEmpty: isEmpty,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _WalletHint(message: detail, isWarning: isEmpty),
                  const SizedBox(height: AppSpacing.xl),
                  _WalletActions(isEmpty: isEmpty),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnlineBadge extends StatelessWidget {
  const _OnlineBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: DriverColors.success.withValues(alpha: 0.1),
        borderRadius: DriverRadius.full,
        border: Border.all(color: DriverColors.success.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: DriverColors.success,
            size: 16,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(
            child: Text(
              DriverHomeStrings.walletOnlineBadge,
              textAlign: TextAlign.center,
              style: AppTextStyles.labelSmall.copyWith(
                color: DriverColors.success,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalancePanel extends StatelessWidget {
  const _BalancePanel({required this.availableBalance, required this.isEmpty});

  final int availableBalance;
  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = isEmpty
        ? SoftMinimalismColors.accentTint
        : DriverColors.bgWarm;
    final borderColor = isEmpty
        ? DriverColors.accent.withValues(alpha: 0.24)
        : DriverStitchStyle.plate;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: AppRadius.xl,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isEmpty
                      ? DriverColors.accent.withValues(alpha: 0.14)
                      : DriverColors.accentLight,
                  borderRadius: AppRadius.md,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: DriverColors.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  DriverHomeStrings.walletBalanceLabel,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: DriverColors.textSecondary,
                    fontWeight: FontWeight.w600,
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
              formatVnd(availableBalance),
              style: AppTextStyles.displayMedium.copyWith(
                color: isEmpty
                    ? DriverColors.accentInk
                    : DriverColors.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletHint extends StatelessWidget {
  const _WalletHint({required this.message, required this.isWarning});

  final String message;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = isWarning
        ? SoftMinimalismColors.accentTint
        : SoftMinimalismColors.background;
    final borderColor = isWarning
        ? DriverColors.accent.withValues(alpha: 0.22)
        : SoftMinimalismColors.outline;
    final iconColor = isWarning ? DriverColors.accentInk : DriverColors.info;
    final textColor = isWarning
        ? DriverColors.accentInk
        : DriverColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: AppRadius.lg,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isWarning
                  ? Icons.warning_amber_rounded
                  : Icons.info_outline_rounded,
              color: iconColor,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: textColor,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletActions extends StatelessWidget {
  const _WalletActions({required this.isEmpty});

  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    final primaryLabel = isEmpty
        ? DriverHomeStrings.walletTopUpNowAction
        : DriverHomeStrings.walletContinueAction;
    final primaryResult = isEmpty
        ? DriverWalletBalanceAction.topUp
        : DriverWalletBalanceAction.continueOnline;
    final secondaryLabel = isEmpty
        ? DriverHomeStrings.walletLaterAction
        : DriverHomeStrings.walletTopUpAction;
    final secondaryResult = isEmpty
        ? DriverWalletBalanceAction.continueOnline
        : DriverWalletBalanceAction.topUp;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          key: const ValueKey('wallet-primary-action'),
          width: double.infinity,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(primaryResult),
              icon: Icon(
                isEmpty ? Icons.add_card_rounded : Icons.check_rounded,
                size: 20,
              ),
              label: Text(primaryLabel, textAlign: TextAlign.center),
              style: FilledButton.styleFrom(
                backgroundColor: DriverColors.accent,
                foregroundColor: DriverColors.bgCard,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                textStyle: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: DriverRadius.full,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(secondaryResult),
              style: TextButton.styleFrom(
                backgroundColor: DriverColors.bgWarm,
                foregroundColor: DriverColors.textPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                textStyle: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: DriverRadius.full,
                ),
              ),
              child: Text(secondaryLabel, textAlign: TextAlign.center),
            ),
          ),
        ),
      ],
    );
  }
}
