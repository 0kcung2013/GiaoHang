import 'package:flutter/material.dart';

import '../../admin/widgets/admin_isometric_selector.dart';
import '../models/support_queue_scope.dart';

enum AdminIncidentFocus { all, overdue, waitingAdmin }

class AdminIncidentsSelector extends StatelessWidget {
  const AdminIncidentsSelector({
    super.key,
    required this.scope,
    required this.focus,
    required this.showCounts,
    required this.activeCount,
    required this.overdueCount,
    required this.waitingAdminCount,
    required this.autoCount,
    required this.onSelectActive,
    required this.onSelectOverdue,
    required this.onSelectWaitingAdmin,
    required this.onSelectAutomatic,
  });

  final SupportQueueScope scope;
  final AdminIncidentFocus focus;
  final bool showCounts;
  final int activeCount;
  final int overdueCount;
  final int waitingAdminCount;
  final int autoCount;
  final VoidCallback onSelectActive;
  final VoidCallback onSelectOverdue;
  final VoidCallback onSelectWaitingAdmin;
  final VoidCallback onSelectAutomatic;

  @override
  Widget build(BuildContext context) => AdminIsometricSelector(
    assetFolder: 'incidents',
    options: [
      AdminIsometricOption(
        key: const Key('admin-incidents-kpi-active'),
        label: 'Cần can thiệp',
        asset: 'active',
        icon: Icons.support_agent_rounded,
        accent: AdminIsometricColors.cyan,
        selected:
            scope == SupportQueueScope.active &&
            focus == AdminIncidentFocus.all,
        badge: showCounts ? '$activeCount' : null,
        badgeLabel: showCounts ? '$activeCount sự cố cần can thiệp' : null,
        onTap: onSelectActive,
      ),
      AdminIsometricOption(
        key: const Key('admin-incidents-kpi-overdue'),
        label: 'Quá hạn SLA',
        asset: 'overdue',
        icon: Icons.timer_off_outlined,
        accent: AdminIsometricColors.coral,
        selected:
            scope == SupportQueueScope.active &&
            focus == AdminIncidentFocus.overdue,
        badge: showCounts ? '$overdueCount' : null,
        badgeLabel: showCounts ? '$overdueCount sự cố quá hạn SLA' : null,
        onTap: onSelectOverdue,
      ),
      AdminIsometricOption(
        key: const Key('admin-incidents-kpi-waiting'),
        label: 'Chờ Admin',
        asset: 'waiting-admin',
        icon: Icons.admin_panel_settings_outlined,
        accent: AdminIsometricColors.amber,
        selected:
            scope == SupportQueueScope.active &&
            focus == AdminIncidentFocus.waitingAdmin,
        badge: showCounts ? '$waitingAdminCount' : null,
        badgeLabel: showCounts ? '$waitingAdminCount sự cố chờ Admin' : null,
        onTap: onSelectWaitingAdmin,
      ),
      AdminIsometricOption(
        key: const Key('admin-incidents-kpi-auto'),
        label: 'Tự động thu hồi',
        asset: 'automatic',
        icon: Icons.auto_mode_rounded,
        accent: AdminIsometricColors.emerald,
        selected: scope == SupportQueueScope.automatic,
        badge: showCounts ? '$autoCount' : null,
        badgeLabel: showCounts ? '$autoCount hồ sơ tự động thu hồi' : null,
        onTap: onSelectAutomatic,
      ),
    ],
  );
}
