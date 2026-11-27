import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../widgets/driver_stitch_card.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_finance_strings.dart';
import '../utils/driver_wallet_period.dart';

class WalletPeriodControls extends StatelessWidget {
  const WalletPeriodControls({
    super.key,
    required this.selection,
    required this.today,
    required this.onPeriodChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
  });
  final DriverWalletPeriodSelection selection;
  final DateTime today;
  final ValueChanged<DriverWalletPeriod> onPeriodChanged;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) => DriverStitchCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final period in DriverWalletPeriod.values)
              ChoiceChip(
                label: Text(switch (period) {
                  DriverWalletPeriod.day => DriverFinanceStrings.day,
                  DriverWalletPeriod.week => DriverFinanceStrings.week,
                  DriverWalletPeriod.month => DriverFinanceStrings.month,
                }),
                selected: selection.period == period,
                onSelected: (_) => onPeriodChanged(period),
                backgroundColor: DriverStitchStyle.tintLow,
                selectedColor: DriverStitchStyle.accent,
                checkmarkColor: DriverStitchStyle.foreground,
                labelStyle: DriverStitchStyle.value.copyWith(
                  color: selection.period == period
                      ? DriverStitchStyle.foreground
                      : DriverStitchStyle.secondary,
                ),
                side: BorderSide.none,
                shape: const RoundedRectangleBorder(
                  borderRadius: DriverRadius.full,
                ),
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: DriverFinanceStrings.previous,
              onPressed: onPrevious,
              style: IconButton.styleFrom(
                backgroundColor: DriverStitchStyle.tint,
                foregroundColor: DriverStitchStyle.foreground,
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: onPickDate,
                style: TextButton.styleFrom(
                  foregroundColor: DriverStitchStyle.foreground,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                ),
                icon: const Icon(
                  Icons.calendar_month_outlined,
                  color: DriverStitchStyle.accentInk,
                  size: 18,
                ),
                label: Text(
                  walletPeriodLabel(selection, today),
                  textAlign: TextAlign.center,
                  style: DriverStitchStyle.value,
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip: DriverFinanceStrings.next,
              onPressed: onNext,
              style: IconButton.styleFrom(
                backgroundColor: DriverStitchStyle.tint,
                foregroundColor: DriverStitchStyle.foreground,
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ],
    ),
  );
}

class WalletPeriodSummary extends StatelessWidget {
  const WalletPeriodSummary({
    super.key,
    required this.transactionCount,
    required this.incomeText,
  });

  final int transactionCount;
  final String incomeText;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Thu nhập kỳ đã chọn $incomeText, $transactionCount giao dịch',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: DriverColors.success.withValues(alpha: 0.08),
          borderRadius: DriverRadius.lg,
          border: Border.all(
            color: DriverColors.success.withValues(alpha: 0.24),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: DriverColors.success.withValues(alpha: 0.14),
                borderRadius: DriverRadius.md,
              ),
              child: const Icon(
                Icons.trending_up_rounded,
                color: DriverColors.success,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thu nhập kỳ đã chọn',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: DriverColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    incomeText,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: DriverColors.success,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: DriverColors.bgCard,
                borderRadius: DriverRadius.full,
              ),
              child: Text(
                '$transactionCount giao dịch',
                style: AppTextStyles.labelSmall.copyWith(
                  color: DriverColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String walletPeriodLabel(
  DriverWalletPeriodSelection selection,
  DateTime today,
) {
  String two(int value) => value.toString().padLeft(2, '0');
  final start = selection.start;
  final todayDate = DateTime(today.year, today.month, today.day);
  if (selection.period == DriverWalletPeriod.day) {
    if (start == todayDate) return 'Hôm nay';
    return '${two(start.day)}/${two(start.month)}/${start.year}';
  }
  if (selection.period == DriverWalletPeriod.month) {
    return 'Tháng ${two(start.month)}/${start.year}';
  }
  final end = selection.endExclusive.subtract(const Duration(days: 1));
  return '${two(start.day)}/${two(start.month)} – '
      '${two(end.day)}/${two(end.month)}';
}
