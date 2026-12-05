import 'package:flutter/material.dart';

import '../../admin/widgets/admin_isometric_selector.dart';

class AdminTransactionsSelector extends StatelessWidget {
  const AdminTransactionsSelector({
    super.key,
    required this.status,
    required this.showCounts,
    required this.totalCount,
    required this.totalMoney,
    required this.completedCount,
    required this.pendingCount,
    required this.failedCount,
    required this.onSelectStatus,
  });

  final String status;
  final bool showCounts;
  final int totalCount;
  final String totalMoney;
  final int completedCount;
  final int pendingCount;
  final int failedCount;
  final ValueChanged<String> onSelectStatus;

  @override
  Widget build(BuildContext context) => AdminIsometricSelector(
    assetFolder: 'transactions',
    options: [
      AdminIsometricOption(
        key: const Key('admin-tx-kpi-total'),
        label: 'Tổng dòng tiền',
        asset: 'all',
        icon: Icons.account_balance_wallet_outlined,
        accent: AdminIsometricColors.cyan,
        selected: status == 'all',
        badge: showCounts ? '$totalCount' : null,
        badgeLabel: showCounts
            ? '$totalCount giao dịch đã tải, tổng $totalMoney'
            : null,
        onTap: () => onSelectStatus('all'),
      ),
      AdminIsometricOption(
        key: const Key('admin-tx-kpi-ok'),
        label: 'Thành công',
        asset: 'completed',
        icon: Icons.check_circle_outline_rounded,
        accent: AdminIsometricColors.emerald,
        selected: status == 'completed',
        badge: showCounts ? '$completedCount' : null,
        badgeLabel: showCounts ? '$completedCount giao dịch thành công' : null,
        onTap: () => onSelectStatus(status == 'completed' ? 'all' : 'completed'),
      ),
      AdminIsometricOption(
        key: const Key('admin-tx-kpi-pending'),
        label: 'Đang chờ / Cần hoàn',
        asset: 'pending',
        icon: Icons.hourglass_bottom_rounded,
        accent: AdminIsometricColors.amber,
        selected: status == 'pending',
        badge: showCounts ? '$pendingCount' : null,
        badgeLabel: showCounts
            ? '$pendingCount giao dịch đang chờ hoặc cần hoàn'
            : null,
        onTap: () => onSelectStatus(status == 'pending' ? 'all' : 'pending'),
      ),
      AdminIsometricOption(
        key: const Key('admin-tx-kpi-failed'),
        label: 'Lỗi / Hết hạn',
        asset: 'failed',
        icon: Icons.error_outline_rounded,
        accent: AdminIsometricColors.coral,
        selected: status == 'failed',
        badge: showCounts ? '$failedCount' : null,
        badgeLabel: showCounts
            ? '$failedCount giao dịch lỗi hoặc hết hạn'
            : null,
        onTap: () => onSelectStatus(status == 'failed' ? 'all' : 'failed'),
      ),
    ],
  );
}
