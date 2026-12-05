import 'package:flutter/material.dart';

import '../../../constants/admin_strings.dart';
import '../../../widgets/admin_isometric_selector.dart';
import '../models/admin_driver_approval_section.dart';

class AdminDriverApprovalSelector extends StatelessWidget {
  const AdminDriverApprovalSelector({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.pendingChanges,
    required this.workspaceHeight,
  });

  final AdminDriverApprovalSection selected;
  final ValueChanged<AdminDriverApprovalSection> onSelected;
  final int pendingChanges;
  final double workspaceHeight;

  @override
  Widget build(BuildContext context) => AdminIsometricSelector(
    assetFolder: 'driver_approval',
    workspaceHeight: workspaceHeight,
    options: [
      for (final section in AdminDriverApprovalSection.values) _option(section),
    ],
  );

  AdminIsometricOption _option(AdminDriverApprovalSection section) {
    final (accent, icon) = switch (section) {
      AdminDriverApprovalSection.pending => (
        AdminIsometricColors.amber,
        Icons.hourglass_top_rounded,
      ),
      AdminDriverApprovalSection.approved => (
        AdminIsometricColors.emerald,
        Icons.verified_user_outlined,
      ),
      AdminDriverApprovalSection.rejected => (
        AdminIsometricColors.coral,
        Icons.cancel_outlined,
      ),
      AdminDriverApprovalSection.profileChanges => (
        AdminIsometricColors.violet,
        Icons.sync_rounded,
      ),
    };
    final showBadge =
        section == AdminDriverApprovalSection.profileChanges &&
        pendingChanges > 0;
    return AdminIsometricOption(
      asset: section.id,
      label: section.label,
      icon: icon,
      accent: accent,
      selected: section == selected,
      onTap: () => onSelected(section),
      badge: showBadge ? '$pendingChanges' : null,
      badgeLabel: showBadge ? AdminStrings.count(pendingChanges) : null,
    );
  }
}
