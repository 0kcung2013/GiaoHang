import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../violations/driver_violation_repository.dart';
import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';
import 'driver_account_section_primitives.dart';

class DriverAccountUtilities extends StatelessWidget {
  const DriverAccountUtilities({
    super.key,
    required this.onViolations,
    required this.onSupport,
    required this.onMenu,
    required this.onNotifications,
  });
  final VoidCallback onViolations;
  final VoidCallback onSupport;
  final VoidCallback onMenu;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) => DriverAccountSectionCard(
    child: ClipRRect(
      borderRadius: DriverAccountStyle.cardRadius,
      child: Material(
        color: DriverColors.bgCard,
        child: Column(
          children: [
            _UtilityRow(
              icon: Icons.gavel_outlined,
              label: driverViolationsTitle,
              onTap: onViolations,
            ),
            const DriverAccountDivider(),
            _UtilityRow(
              icon: Icons.help_outline_rounded,
              label: DriverAccountStrings.support,
              onTap: onSupport,
            ),
            const DriverAccountDivider(),
            _UtilityRow(
              icon: Icons.menu_rounded,
              label: DriverAccountStrings.menu,
              onTap: onMenu,
            ),
            const DriverAccountDivider(),
            _UtilityRow(
              icon: Icons.notifications_none_rounded,
              label: DriverAccountStrings.notifications,
              onTap: onNotifications,
            ),
          ],
        ),
      ),
    ),
  );
}

class _UtilityRow extends StatelessWidget {
  const _UtilityRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          DriverAccountSectionIcon(icon: icon),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: Text(label, style: DriverAccountStyle.value)),
          const SizedBox(width: AppSpacing.sm),
          const Icon(
            Icons.chevron_right_rounded,
            color: DriverAccountStyle.secondary,
            size: 20,
          ),
        ],
      ),
    ),
  );
}
