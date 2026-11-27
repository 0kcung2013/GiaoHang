import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_finance_strings.dart';

enum DriverFinanceTab { wallet, income }

class DriverFinanceTabs extends StatelessWidget {
  const DriverFinanceTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final DriverFinanceTab selected;
  final ValueChanged<DriverFinanceTab> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xs),
    decoration: const BoxDecoration(
      color: DriverStitchStyle.tintLow,
      borderRadius: DriverRadius.full,
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tab in DriverFinanceTab.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: tab == selected,
                child: Material(
                  color: tab == selected
                      ? DriverColors.bgCard
                      : Colors.transparent,
                  borderRadius: DriverRadius.full,
                  child: InkWell(
                    borderRadius: DriverRadius.full,
                    onTap: () => onChanged(tab),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              tab == DriverFinanceTab.wallet
                                  ? Icons.account_balance_wallet_outlined
                                  : Icons.trending_up_rounded,
                              size: 18,
                              color: tab == selected
                                  ? DriverStitchStyle.accentInk
                                  : DriverStitchStyle.secondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                tab == DriverFinanceTab.wallet
                                    ? DriverFinanceStrings.wallet
                                    : DriverFinanceStrings.income,
                                textAlign: TextAlign.center,
                                style: DriverStitchStyle.value.copyWith(
                                  color: tab == selected
                                      ? DriverStitchStyle.accentInk
                                      : DriverStitchStyle.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
