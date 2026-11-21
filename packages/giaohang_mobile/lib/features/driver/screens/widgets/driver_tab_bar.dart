import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

class DriverTabBar extends StatelessWidget {
  const DriverTabBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  static const _destinations = [
    (0, 'Tổng quan', Icons.home_outlined, Icons.home_rounded),
    (1, 'Đơn hàng', Icons.list_alt_outlined, Icons.list_alt_rounded),
    (4, 'Tìm đơn', Icons.map_outlined, Icons.map_rounded),
    (
      2,
      'Ví',
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet_rounded,
    ),
    (3, 'Tài khoản', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgCard,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final (index, label, icon, selectedIcon)
                        in _destinations)
                      Expanded(
                        child: _Destination(
                          label: label,
                          icon: currentIndex == index ? selectedIcon : icon,
                          selected: currentIndex == index,
                          onTap: () => onSelected(index),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: AppColors.bgCard,
        borderRadius: AppRadius.md,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.md,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.xl5),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  Container(
                    width: AppSpacing.xl5,
                    height: AppSpacing.xl3,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.accentLight : null,
                      borderRadius: AppRadius.full,
                    ),
                    child: Icon(icon, size: 22, color: foreground),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: foreground,
                      height: 1.2,
                      letterSpacing: 0,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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
