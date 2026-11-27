import 'package:flutter/material.dart';
import 'driver_ui_tokens.dart';
import 'package:go_router/go_router.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../core/services/auth_service.dart';
import 'driver_drawer_availability.dart';
import '../../dispatch_preferences/dispatch_preferences_strings.dart';
import '../../violations/driver_violation_repository.dart';
import '../../../help_center/help_center_strings.dart';

class DriverDrawer extends StatelessWidget {
  const DriverDrawer({
    super.key,
    required this.currentIndex,
    required this.onNavigate,
    this.userId,
  });

  final int currentIndex;
  final ValueChanged<int> onNavigate;
  final String? userId;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: DriverColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl2),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: DriverColors.accentLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_shipping_rounded,
                            color: DriverColors.accentInk,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Không gian tài xế',
                                style: AppTextStyles.headingSmall.copyWith(
                                  color: DriverColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: DriverColors.accentLight),
                  if (userId != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.xs,
                      ),
                      child: DriverDrawerAvailability(userId: userId!),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  _DrawerItem(
                    icon: Icons.home_rounded,
                    label: 'Tổng quan',
                    active: currentIndex == 0,
                    onTap: () => _navigate(context, 0),
                  ),
                  _DrawerItem(
                    icon: Icons.tune_rounded,
                    label: DispatchPreferencesStrings.title,
                    active: currentIndex == 5,
                    onTap: () => _navigate(context, 5),
                  ),
                  _DrawerItem(
                    icon: Icons.list_alt_rounded,
                    label: 'Đơn hàng',
                    active: currentIndex == 1,
                    onTap: () => _navigate(context, 1),
                  ),
                  _DrawerItem(
                    icon: Icons.map_rounded,
                    label: 'FreePick',
                    active: currentIndex == 4,
                    onTap: () => _navigate(context, 4),
                  ),
                  _DrawerItem(
                    icon: Icons.account_balance_wallet_rounded,
                    label: 'Ví & Thu nhập',
                    active: currentIndex == 2,
                    onTap: () => _navigate(context, 2),
                  ),
                  _DrawerItem(
                    icon: Icons.gavel_rounded,
                    label: driverViolationsTitle,
                    active: currentIndex == driverViolationsTabIndex,
                    onTap: () => _navigate(context, driverViolationsTabIndex),
                  ),
                  _DrawerItem(
                    icon: Icons.person_rounded,
                    label: 'Tài khoản',
                    active: currentIndex == 3,
                    onTap: () => _navigate(context, 3),
                  ),
                  _DrawerItem(
                    icon: Icons.support_agent_rounded,
                    label: HelpCenterStrings.title,
                    onTap: () {
                      Navigator.of(context).pop();
                      context.push('/help');
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: DriverColors.border),
            _DrawerItem(
              icon: Icons.logout_rounded,
              label: 'Đăng xuất',
              color: DriverColors.error,
              onTap: () => _confirmSignOut(context),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  void _navigate(BuildContext context, int index) {
    Navigator.of(context).pop();
    onNavigate(index);
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    Navigator.of(context).pop();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _LogoutSheet(),
    );
    if (confirmed == true) await AuthService().signOut();
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final itemColor =
        color ?? (active ? DriverColors.accentInk : DriverColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Material(
        color: active ? DriverColors.bgWarm : Colors.transparent,
        borderRadius: DriverRadius.lg,
        child: InkWell(
          onTap: onTap,
          borderRadius: DriverRadius.lg,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(icon, color: itemColor, size: 22),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: itemColor,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (active)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: DriverColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutSheet extends StatelessWidget {
  const _LogoutSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(AppSpacing.lg),
        padding: const EdgeInsets.all(AppSpacing.xl2),
        decoration: BoxDecoration(
          color: DriverColors.bgCard,
          borderRadius: DriverRadius.xl2,
          boxShadow: AppShadow.elevated,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đăng xuất?',
              style: AppTextStyles.headingMedium.copyWith(
                color: DriverColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Bạn có chắc muốn đăng xuất khỏi tài khoản tài xế này không?',
              style: AppTextStyles.bodyMedium.copyWith(
                color: DriverColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl2),
            Row(
              children: [
                Expanded(
                  child: _SheetButton(
                    label: 'Huỷ',
                    foreground: DriverColors.textPrimary,
                    background: DriverColors.bgLight,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _SheetButton(
                    label: 'Đăng xuất',
                    foreground: DriverColors.textOnAccent,
                    background: DriverColors.accent,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.foreground,
    required this.background,
    required this.onTap,
  });

  final String label;
  final Color foreground;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Material(
        color: background,
        borderRadius: DriverRadius.full,
        child: InkWell(
          onTap: onTap,
          borderRadius: DriverRadius.full,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.labelLarge.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
