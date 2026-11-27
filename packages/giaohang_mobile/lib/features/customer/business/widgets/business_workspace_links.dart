import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';

import '../../screens/account/widgets/customer_wallet_card.dart';
import '../business_activity_screen.dart';
import '../business_strings.dart';
import 'business_ui.dart';

class BusinessWorkspaceLinks extends StatelessWidget {
  const BusinessWorkspaceLinks({
    super.key,
    required this.workspace,
    required this.onOpen,
  });
  final BusinessWorkspace workspace;
  final ValueChanged<Widget> onOpen;

  @override
  Widget build(BuildContext context) => BusinessSurface(
    child: Column(
      children: [
        BusinessNavigationTile(
          title: BusinessText.mainWallet,
          icon: Icons.account_balance_wallet_outlined,
          onTap: () => onOpen(
            Scaffold(
              backgroundColor: SoftMinimalismColors.background,
              appBar: businessAppBar(BusinessText.mainWallet),
              body: const SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(AppSpacing.screenH),
                  child: CustomerWalletCard(),
                ),
              ),
            ),
          ),
        ),
        for (final entry in [
          ('orders', BusinessText.orders, Icons.inventory_2_outlined),
          ('transactions', BusinessText.transactions, Icons.swap_horiz_rounded),
          ('audit', BusinessText.audit, Icons.history_rounded),
        ]) ...[
          const Divider(height: 1, color: SoftMinimalismColors.outline),
          BusinessNavigationTile(
            title: entry.$2,
            icon: entry.$3,
            onTap: () => onOpen(
              BusinessActivityScreen(
                workspace: workspace,
                kind: entry.$1,
                title: entry.$2,
              ),
            ),
          ),
        ],
        const Divider(height: 1, color: SoftMinimalismColors.outline),
        BusinessNavigationTile(
          title: BusinessReportStrings.title,
          icon: Icons.summarize_outlined,
          onTap: () =>
              onOpen(BusinessReportScreen(customerId: workspace.ownerId!)),
        ),
      ],
    ),
  );
}
