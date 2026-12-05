import 'package:flutter/material.dart';

import '../../admin/widgets/admin_isometric_selector.dart';
import '../models/archived_journey_order.dart';

enum AdminJourneyGroup {
  all(
    'all',
    'Tất cả hành trình',
    Icons.route_rounded,
    AdminIsometricColors.cyan,
  ),
  inTransit(
    'in-transit',
    'Đang vận chuyển',
    Icons.navigation_rounded,
    AdminIsometricColors.amber,
  ),
  delivered(
    'delivered',
    'Đã giao',
    Icons.flag_rounded,
    AdminIsometricColors.emerald,
  ),
  exceptions(
    'exceptions',
    'Tạm giữ / Hủy / Hoàn',
    Icons.warning_amber_rounded,
    AdminIsometricColors.coral,
  );

  const AdminJourneyGroup(this.asset, this.label, this.icon, this.accent);
  final String asset, label;
  final IconData icon;
  final Color accent;

  bool includes(ArchivedJourneyOrder journey) => switch (this) {
    all => true,
    inTransit => const {
      'assigned',
      'picking_up',
      'delivering',
    }.contains(journey.order.status),
    delivered => journey.order.status == 'delivered',
    exceptions => const {
      'risk_hold',
      'return_approved',
      'returning',
      'returned',
      'cancelled',
    }.contains(journey.order.status),
  };
}

class AdminJourneyStatusSelector extends StatelessWidget {
  const AdminJourneyStatusSelector({
    super.key,
    required this.journeys,
    required this.showCounts,
    required this.selected,
    required this.onSelected,
  });

  final List<ArchivedJourneyOrder> journeys;
  final bool showCounts;
  final AdminJourneyGroup selected;
  final ValueChanged<AdminJourneyGroup> onSelected;

  @override
  Widget build(BuildContext context) => AdminIsometricSelector(
    assetFolder: 'journeys',
    options: [for (final group in AdminJourneyGroup.values) _option(group)],
  );

  AdminIsometricOption _option(AdminJourneyGroup group) {
    final count = showCounts ? journeys.where(group.includes).length : null;
    return AdminIsometricOption(
      key: Key(
        'admin-journeys-kpi-${group == AdminJourneyGroup.all ? 'total' : group.asset}',
      ),
      label: group.label,
      asset: group.asset,
      icon: group.icon,
      accent: group.accent,
      selected: selected == group,
      badge: count == null ? null : '$count',
      badgeLabel: count == null ? null : '$count hành trình trong kết quả',
      onTap: () => onSelected(group),
    );
  }
}
