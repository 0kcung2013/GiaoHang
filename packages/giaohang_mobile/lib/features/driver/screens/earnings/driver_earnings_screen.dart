import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:url_launcher/link.dart';

import '../../../../core/providers/driver_wallet_providers.dart';
import '../widgets/driver_stitch_style.dart';
import 'models/driver_demo_wallet.dart';
import 'utils/driver_finance_strings.dart';
import 'widgets/driver_demo_withdraw_sheet.dart';
import 'widgets/driver_wallet_content.dart';
import 'widgets/wallet_topup_sheet.dart';

class DriverEarningsScreen extends ConsumerStatefulWidget {
  const DriverEarningsScreen({super.key});

  @override
  ConsumerState<DriverEarningsScreen> createState() =>
      _DriverEarningsScreenState();
}

class _DriverEarningsScreenState extends ConsumerState<DriverEarningsScreen>
    with WidgetsBindingObserver {
  final _demoWallet = DriverDemoWallet();
  bool _withdrawInProgress = false;
  bool _topUpInProgress = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(driverWalletChangesProvider, (previous, next) {
      final previousRevision = previous?.valueOrNull;
      final nextRevision = next.valueOrNull;
      if (previousRevision != null &&
          nextRevision != null &&
          previousRevision != nextRevision) {
        _refresh();
      }
    });
    final summary = ref.watch(driverWalletSummaryProvider);
    final transactions = ref.watch(driverWalletTransactionsProvider);
    if (summary.hasError || transactions.hasError) {
      return Center(
        child: IconButton.filledTonal(
          tooltip: 'Tải lại ví',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      );
    }
    final wallet = summary.valueOrNull;
    final history = transactions.valueOrNull;
    if (wallet == null || history == null) {
      return const Center(
        child: Icon(
          Icons.account_balance_wallet_rounded,
          color: DriverColors.textMuted,
          size: 42,
        ),
      );
    }
    return DriverWalletContent(
      summary: wallet,
      transactions: history,
      onTopUp: _topUp,
      onWithdraw: _withdrawDemo,
      demoWithdrawals: _demoWallet.withdrawals,
    );
  }

  void _refresh() {
    ref.invalidate(driverWalletSummaryProvider);
    ref.invalidate(driverWalletTransactionsProvider);
  }

  Future<void> _withdrawDemo() async {
    if (_withdrawInProgress) return;
    _withdrawInProgress = true;
    try {
      final amount = await showDriverDemoWithdrawSheet(
        context,
        balance: _demoWallet.balance,
      );
      if (!mounted ||
          amount == null ||
          !_demoWallet.withdraw(amount, DateTime.now())) {
        return;
      }
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            DriverFinanceStrings.demoWithdrawDone,
            style: DriverStitchStyle.body.copyWith(color: DriverColors.bgCard),
          ),
        ),
      );
    } finally {
      _withdrawInProgress = false;
    }
  }

  Future<void> _topUp() async {
    if (_topUpInProgress) return;
    _topUpInProgress = true;
    try {
      final amount = await showWalletTopupSheet(context);
      if (amount == null || !mounted) return;
      final uri = await ref
          .read(driverWalletServiceProvider)
          .createTopupPaymentUrl(amount);
      if (!mounted) return;
      if (!kIsWeb &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text(DriverFinanceStrings.viaPayos),
          content: const Text(DriverFinanceStrings.checkoutHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(DriverFinanceStrings.closeCheckout),
            ),
            Link(
              uri: uri,
              target: LinkTarget.blank,
              builder: (_, follow) => FilledButton(
                onPressed: follow,
                child: const Text(DriverFinanceStrings.openPayos),
              ),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(DriverFinanceStrings.checkoutError),
          backgroundColor: DriverColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      _topUpInProgress = false;
    }
  }
}
