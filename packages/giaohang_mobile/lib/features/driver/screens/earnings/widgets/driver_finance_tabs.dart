import 'package:flutter/material.dart';

import '../../widgets/driver_tab_selector.dart';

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
  Widget build(BuildContext context) {
    return DriverTabSelector(
      labels: const {
        DriverFinanceTab.wallet: 'Ví',
        DriverFinanceTab.income: 'Thu nhập',
      },
      selected: selected,
      onChanged: onChanged,
    );
  }
}
