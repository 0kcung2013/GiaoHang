import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../../core/utils/vnd_input_formatter.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_finance_strings.dart';

Future<int?> showDriverDemoWithdrawSheet(
  BuildContext context, {
  required int balance,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  constraints: const BoxConstraints(maxWidth: 544),
  builder: (_) => _DriverDemoWithdrawSheet(balance: balance),
);

class _DriverDemoWithdrawSheet extends StatefulWidget {
  const _DriverDemoWithdrawSheet({required this.balance});

  final int balance;

  @override
  State<_DriverDemoWithdrawSheet> createState() =>
      _DriverDemoWithdrawSheetState();
}

class _DriverDemoWithdrawSheetState extends State<_DriverDemoWithdrawSheet> {
  int _amount = 0;
  bool _hasAmount = false;
  bool _submitted = false;

  void _submit() {
    if (_submitted) return;
    _submitted = true;
    Navigator.of(context).pop(_amount);
  }

  @override
  Widget build(BuildContext context) {
    final valid = _amount > 0 && _amount <= widget.balance;
    final error = _amount > widget.balance
        ? DriverFinanceStrings.demoInsufficientBalance
        : _hasAmount && _amount == 0
        ? DriverFinanceStrings.demoInvalidAmount
        : null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: SoftMinimalismRadius.sheet,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          DriverFinanceStrings.demoWithdraw,
                          style: DriverStitchStyle.heading,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: DriverFinanceStrings.closeCheckout,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  DriverFinanceStrings.demoWithdrawNotice,
                  style: DriverStitchStyle.body,
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: const BoxDecoration(
                    color: DriverStitchStyle.tintLow,
                    borderRadius: AppRadius.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DriverFinanceStrings.demoBalance,
                        style: DriverStitchStyle.caption,
                      ),
                      Text(
                        formatVnd(widget.balance),
                        style: DriverStitchStyle.heading,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  key: const ValueKey('driver-demo-withdraw-amount'),
                  style: DriverStitchStyle.value,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [VndInputFormatter()],
                  onChanged: (value) => setState(() {
                    _amount = parseVndInput(value);
                    _hasAmount = value.isNotEmpty;
                  }),
                  decoration: InputDecoration(
                    labelText: DriverFinanceStrings.demoWithdrawAmount,
                    labelStyle: DriverStitchStyle.body,
                    floatingLabelStyle: DriverStitchStyle.value,
                    errorText: error,
                    errorStyle: DriverStitchStyle.caption.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    errorMaxLines: 3,
                    border: const OutlineInputBorder(
                      borderRadius: AppRadius.lg,
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: AppRadius.lg,
                      borderSide: BorderSide(
                        color: DriverStitchStyle.foreground,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                if (valid) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '${DriverFinanceStrings.demoBalanceAfter} · ${formatVnd(widget.balance - _amount)}',
                    style: DriverStitchStyle.body,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: valid ? _submit : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverStitchStyle.accent,
                    foregroundColor: DriverStitchStyle.foreground,
                    minimumSize: const Size(48, 48),
                    shape: const StadiumBorder(),
                    textStyle: DriverStitchStyle.value,
                  ),
                  child: const Text(DriverFinanceStrings.demoWithdrawConfirm),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
