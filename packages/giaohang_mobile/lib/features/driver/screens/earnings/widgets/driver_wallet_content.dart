import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../../../../../core/models/driver_wallet.dart';
import '../../widgets/driver_stitch_style.dart';
import '../models/driver_demo_wallet.dart';
import 'driver_demo_wallet_history.dart';
import 'driver_finance_tabs.dart';
import 'driver_income_content.dart';
import 'wallet_balance_hero.dart';
import 'wallet_transaction_list.dart';

class DriverWalletContent extends StatefulWidget {
  const DriverWalletContent({
    super.key,
    required this.summary,
    required this.transactions,
    required this.onTopUp,
    this.onWithdraw,
    this.demoWithdrawals = const [],
    this.now,
  });

  final DriverWalletSummary summary;
  final List<DriverWalletTransaction> transactions;
  final VoidCallback onTopUp;
  final VoidCallback? onWithdraw;
  final List<DriverDemoWithdrawal> demoWithdrawals;
  final DateTime? now;

  @override
  State<DriverWalletContent> createState() => _DriverWalletContentState();
}

class _DriverWalletContentState extends State<DriverWalletContent> {
  late final DateTime _today;
  DriverFinanceTab _selectedTab = DriverFinanceTab.wallet;

  @override
  void initState() {
    super.initState();
    _today = VietnamTime.now(clock: widget.now);
  }

  @override
  Widget build(BuildContext context) {
    final visibleTransactions =
        widget.transactions
            .where((transaction) => transaction.isVisibleInHistory)
            .toList()
          ..sort((left, right) => right.createdAt.compareTo(left.createdAt));

    return ColoredBox(
      color: DriverStitchStyle.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 544),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xl2,
            ),
            children: [
              DriverFinanceTabs(
                selected: _selectedTab,
                onChanged: (tab) => setState(() => _selectedTab = tab),
              ),
              const SizedBox(height: AppSpacing.lg),
              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppDuration.fast,
                switchInCurve: AppCurve.decelerate,
                switchOutCurve: AppCurve.accelerate,
                child: _selectedTab == DriverFinanceTab.wallet
                    ? _WalletTabContent(
                        key: const ValueKey('driver-wallet-tab'),
                        summary: widget.summary,
                        transactions: visibleTransactions,
                        today: _today,
                        onTopUp: widget.onTopUp,
                        onWithdraw: widget.onWithdraw,
                        demoWithdrawals: widget.demoWithdrawals,
                      )
                    : DriverIncomeContent(
                        key: const ValueKey('driver-income-tab'),
                        transactions: visibleTransactions,
                        today: _today,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletTabContent extends StatelessWidget {
  const _WalletTabContent({
    super.key,
    required this.summary,
    required this.transactions,
    required this.today,
    required this.onTopUp,
    this.onWithdraw,
    required this.demoWithdrawals,
  });

  final DriverWalletSummary summary;
  final List<DriverWalletTransaction> transactions;
  final DateTime today;
  final VoidCallback onTopUp;
  final VoidCallback? onWithdraw;
  final List<DriverDemoWithdrawal> demoWithdrawals;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WalletBalanceHero(
          summary: summary,
          onTopUp: onTopUp,
          onWithdraw: onWithdraw,
        ),
        if (demoWithdrawals.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          DriverDemoWalletHistory(withdrawals: demoWithdrawals),
        ],
        const SizedBox(height: AppSpacing.xl2),
        Row(
          children: [
            Expanded(
              child: Text('Lịch sử ví', style: DriverStitchStyle.heading),
            ),
            Text(
              '${transactions.length} giao dịch',
              style: DriverStitchStyle.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        WalletTransactionList(transactions: transactions, today: today),
      ],
    );
  }
}
