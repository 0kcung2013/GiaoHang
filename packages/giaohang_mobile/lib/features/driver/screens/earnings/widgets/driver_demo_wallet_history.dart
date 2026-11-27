import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../widgets/driver_stitch_style.dart';
import '../models/driver_demo_wallet.dart';
import '../utils/driver_finance_strings.dart';

class DriverDemoWalletHistory extends StatelessWidget {
  const DriverDemoWalletHistory({super.key, required this.withdrawals});

  final List<DriverDemoWithdrawal> withdrawals;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: DriverStitchStyle.tintLow,
        borderRadius: AppRadius.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              DriverFinanceStrings.demoHistory,
              style: DriverStitchStyle.heading,
            ),
          ),
          for (final withdrawal in withdrawals)
            ..._entry(withdrawal, localizations),
        ],
      ),
    );
  }

  List<Widget> _entry(
    DriverDemoWithdrawal withdrawal,
    MaterialLocalizations localizations,
  ) {
    final date = VietnamTime.toWallClock(withdrawal.createdAt);
    final day = localizations.formatShortDate(date);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: true,
    );
    return [
      const Divider(height: AppSpacing.xl),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          Text(
            DriverFinanceStrings.demoWithdraw,
            style: DriverStitchStyle.value,
          ),
          Text(
            '−${formatVnd(withdrawal.amount)}',
            style: DriverStitchStyle.value,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        '${DriverFinanceStrings.demoBalanceAfter} · ${formatVnd(withdrawal.balanceAfter)}',
        style: DriverStitchStyle.caption,
      ),
      Text('$day · $time', style: DriverStitchStyle.caption),
    ];
  }
}
