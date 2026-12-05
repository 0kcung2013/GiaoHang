import 'package:flutter/material.dart';

import '../../../admin/widgets/admin_isometric_selector.dart';
import '../../models/staff_account.dart';

class AdminUsersKpiBar extends StatelessWidget {
  const AdminUsersKpiBar({
    required this.accounts,
    required this.hasMore,
    required this.loading,
    required this.activeRole,
    required this.disabledOnly,
    required this.onFilterRole,
    required this.onToggleDisabled,
    required this.onResetAll,
    super.key,
  });

  final List<StaffAccount> accounts;
  final bool hasMore;
  final bool loading;
  final String? activeRole;
  final bool disabledOnly;
  final ValueChanged<String> onFilterRole;
  final VoidCallback onToggleDisabled;
  final VoidCallback onResetAll;

  @override
  Widget build(BuildContext context) {
    final showAll = activeRole == null && !disabledOnly;

    AdminIsometricOption option({
      required String id,
      required String label,
      required IconData icon,
      required Color accent,
      required int count,
      required bool selected,
      required VoidCallback onTap,
    }) {
      final badge = !loading && (showAll || selected)
          ? '$count${selected && hasMore ? '+' : ''}'
          : null;
      return AdminIsometricOption(
        key: ValueKey('admin-users-kpi-$id'),
        asset: id,
        label: label,
        icon: icon,
        accent: accent,
        selected: selected,
        onTap: onTap,
        badge: badge,
        badgeLabel: badge == null ? null : '$badge tài khoản trong kết quả',
      );
    }

    return AdminIsometricSelector(
      assetFolder: 'users',
      options: [
        option(
          id: 'all',
          label: 'Tất cả tài khoản',
          icon: Icons.people_alt_outlined,
          accent: AdminIsometricColors.cyan,
          count: accounts.length,
          selected: showAll,
          onTap: onResetAll,
        ),
        option(
          id: 'customer',
          label: 'Khách hàng',
          icon: Icons.storefront_outlined,
          accent: AdminIsometricColors.emerald,
          count: accounts.where((account) => account.role == 'customer').length,
          selected: activeRole == 'customer' && !disabledOnly,
          onTap: () => onFilterRole('customer'),
        ),
        option(
          id: 'driver',
          label: 'Tài xế',
          icon: Icons.two_wheeler_rounded,
          accent: AdminIsometricColors.amber,
          count: accounts.where((account) => account.role == 'driver').length,
          selected: activeRole == 'driver' && !disabledOnly,
          onTap: () => onFilterRole('driver'),
        ),
        option(
          id: 'disabled',
          label: 'Đang khóa',
          icon: Icons.lock_outline_rounded,
          accent: AdminIsometricColors.coral,
          count: accounts.where((account) => account.disabled).length,
          selected: disabledOnly,
          onTap: onToggleDisabled,
        ),
      ],
    );
  }
}
