import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';

class AdminTransactionHeading extends StatelessWidget {
  const AdminTransactionHeading({
    required this.title,
    required this.amount,
    required this.countLabel,
    required this.onRefresh,
    super.key,
  });

  final String title;
  final String? amount;
  final String? countLabel;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 3,
            height: 18,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: ReviewHudColors.cyan,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: Text(
              title,
              style: AppTextStyles.headingMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (amount case final value?) _badge(value, ReviewHudColors.emerald),
          if (countLabel case final value?) _badge(value, ReviewHudColors.cyan),
          IconButton(
            tooltip: TransactionStrings.refresh,
            color: ReviewHudColors.cyan,
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 19),
          ),
        ],
      ),
    ],
  );

  Widget _badge(String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      value,
      style: AppTextStyles.mono.copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

class AdminTransactionCharts extends StatelessWidget {
  const AdminTransactionCharts({
    required this.flow,
    required this.sources,
    required this.ratio,
    super.key,
  });

  final Widget flow, sources, ratio;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 1000 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: flow),
            const SizedBox(width: 12),
            Expanded(flex: 4, child: sources),
            const SizedBox(width: 12),
            Expanded(flex: 3, child: ratio),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          flow,
          const SizedBox(height: 10),
          sources,
          const SizedBox(height: 10),
          ratio,
        ],
      );
    },
  );
}

class AdminTransactionFilterPanel extends StatelessWidget {
  const AdminTransactionFilterPanel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xEB071428),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: ReviewHudColors.border),
    ),
    child: child,
  );
}
