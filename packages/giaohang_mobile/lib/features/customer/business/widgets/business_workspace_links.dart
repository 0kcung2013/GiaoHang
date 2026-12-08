import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';

import '../../screens/account/widgets/customer_wallet_card.dart';
import '../business_activity_screen.dart';
import '../business_strings.dart';
import 'business_employee_widgets.dart';
import 'business_ui.dart';

/// Màn Ví chính của doanh nghiệp, dùng chung cho trang chủ và trang quản lý.
Widget businessWalletScreen() => Scaffold(
  backgroundColor: AppColors.bgLight,
  appBar: businessAppBar(BusinessText.mainWallet),
  body: const SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.screenH),
      child: CustomerWalletCard(),
    ),
  ),
);

/// Lối tắt quản lý doanh nghiệp: ví, đơn, dòng tiền, đối chứng, báo cáo.
class BusinessWorkspaceLinks extends StatelessWidget {
  const BusinessWorkspaceLinks({
    super.key,
    required this.workspace,
    required this.onOpen,
  });
  final BusinessWorkspace workspace;
  final ValueChanged<Widget> onOpen;

  @override
  Widget build(BuildContext context) {
    BusinessShortcut activity(
      String kind,
      String title,
      IconData icon,
      BusinessRoomArt? art,
    ) => BusinessShortcut(
      icon: icon,
      art: art,
      label: title,
      onTap: () => onOpen(
        BusinessActivityScreen(workspace: workspace, kind: kind, title: title),
      ),
    );
    return BusinessShortcutGrid(
      shortcuts: [
        BusinessShortcut(
          icon: Icons.account_balance_wallet_outlined,
          art: BusinessRoomArt.finance,
          label: BusinessText.mainWallet,
          onTap: () => onOpen(businessWalletScreen()),
        ),
        activity(
          'orders',
          BusinessText.orders,
          Icons.inventory_2_outlined,
          BusinessRoomArt.orders,
        ),
        activity(
          'transactions',
          BusinessText.transactions,
          Icons.swap_horiz_rounded,
          BusinessRoomArt.finance,
        ),
        activity('audit', BusinessText.audit, Icons.history_rounded, null),
        BusinessShortcut(
          icon: Icons.summarize_outlined,
          art: BusinessRoomArt.reports,
          label: BusinessReportStrings.title,
          onTap: () =>
              onOpen(BusinessReportScreen(customerId: workspace.ownerId!)),
        ),
      ],
    );
  }
}
