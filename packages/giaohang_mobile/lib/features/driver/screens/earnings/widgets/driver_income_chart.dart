import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/utils/money_formatter.dart';
import '../../widgets/driver_stitch_card.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_finance_strings.dart';
import '../utils/driver_income_breakdown.dart';
import '../utils/driver_wallet_period.dart';

class DriverIncomeChart extends StatelessWidget {
  const DriverIncomeChart({
    super.key,
    required this.buckets,
    required this.totalIncome,
    this.transactionCount = 0,
    this.period = DriverWalletPeriod.week,
  });
  final List<DriverIncomeBucket> buckets;
  final int totalIncome;
  final int transactionCount;
  final DriverWalletPeriod period;

  @override
  Widget build(BuildContext context) {
    final maxAmount = buckets.fold<int>(
      0,
      (maximum, bucket) => math.max(maximum, bucket.amount),
    );
    final title = switch (period) {
      DriverWalletPeriod.day => DriverFinanceStrings.chartDay,
      DriverWalletPeriod.month => DriverFinanceStrings.chartMonth,
      _ => DriverFinanceStrings.chart,
    };
    return Column(
      key: const ValueKey('driver-income-chart'),
      children: [
        DriverStitchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      DriverFinanceStrings.periodIncome,
                      style: DriverStitchStyle.value.copyWith(
                        color: DriverStitchStyle.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: DriverStitchStyle.tintLow,
                      borderRadius: DriverRadius.full,
                    ),
                    child: Text(
                      DriverFinanceStrings.incomeSummaryCount(transactionCount),
                      style: DriverStitchStyle.caption,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                formatVnd(totalIncome),
                style: AppTextStyles.displayMedium.copyWith(
                  color: DriverStitchStyle.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        DriverStitchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bar_chart_rounded,
                        size: 18,
                        color: DriverStitchStyle.accentInk,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(title, style: DriverStitchStyle.heading),
                      ),
                    ],
                  ),
                  Text(
                    DriverFinanceStrings.thousandUnit,
                    style: DriverStitchStyle.caption,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl2),
              LayoutBuilder(
                builder: (context, constraints) {
                  final scale = MediaQuery.textScalerOf(context).scale(11) / 11;
                  final plotWidth = math.max(
                    constraints.maxWidth,
                    44.0 * scale * buckets.length,
                  );
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: plotWidth,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var index = 0; index < buckets.length; index++)
                            Expanded(
                              child: _IncomeBar(
                                bucket: buckets[index],
                                maxAmount: maxAmount,
                                index: index,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IncomeBar extends StatelessWidget {
  const _IncomeBar({
    required this.bucket,
    required this.maxAmount,
    required this.index,
  });
  final DriverIncomeBucket bucket;
  final int maxAmount;
  final int index;

  @override
  Widget build(BuildContext context) {
    final fraction = maxAmount == 0
        ? 0.0
        : (bucket.amount / maxAmount).clamp(0.0, 1.0);
    final highest = bucket.amount > 0 && bucket.amount == maxAmount;
    final amount = bucket.amount == 0
        ? '0k'
        : bucket.amount % 1000 == 0
        ? '${bucket.amount ~/ 1000}k'
        : '${(bucket.amount / 1000).toStringAsFixed(1).replaceAll('.', ',')}k';
    return Tooltip(
      message: '${bucket.label}, ${formatVnd(bucket.amount)}',
      child: Semantics(
        label: '${bucket.label}, ${formatVnd(bucket.amount)}',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                amount,
                style: DriverStitchStyle.caption.copyWith(
                  color: highest
                      ? DriverStitchStyle.accentInk
                      : DriverStitchStyle.secondary,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 120,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    key: ValueKey('driver-income-bar-$index'),
                    height: 120 * fraction,
                    width: 32,
                    decoration: BoxDecoration(
                      color: highest
                          ? DriverStitchStyle.accent
                          : DriverStitchStyle.avatar,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                bucket.label,
                style: DriverStitchStyle.caption.copyWith(
                  color: highest
                      ? DriverStitchStyle.accentInk
                      : DriverStitchStyle.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
