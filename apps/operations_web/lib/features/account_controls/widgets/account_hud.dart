import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/account_strings.dart';
import '../controllers/account_directory_controller.dart';
import '../models/staff_account.dart';
import '../utils/account_ui.dart';

Color accountRoleHudColor(String role) => switch (role) {
  'customer' => ReviewHudColors.cyan,
  'driver' => ReviewHudColors.amber,
  'support' => ReviewHudColors.violet,
  'admin' => ReviewHudColors.blue,
  _ => ReviewHudColors.cyan,
};

IconData accountRoleIcon(StaffAccount account) {
  if (account.role == 'driver') return Icons.two_wheeler_rounded;
  if (account.role == 'customer' && account.customerType == 'business') {
    return Icons.storefront_rounded;
  }
  if (account.role == 'customer') return Icons.person_outline_rounded;
  if (account.role == 'support') return Icons.support_agent_rounded;
  return Icons.admin_panel_settings_outlined;
}

/// Thanh tiêu đề Command Center HUD cho tab Người dùng (`/support-accounts`).
class AccountHudTopHeader extends StatelessWidget {
  const AccountHudTopHeader({
    required this.totalCount,
    required this.customerCount,
    required this.driverCount,
    required this.disabledCount,
    required this.loading,
    required this.onRefresh,
    required this.onResetFilters,
    required this.onFilterRole,
    required this.onFilterDisabled,
    super.key,
  });

  final int totalCount;
  final int customerCount;
  final int driverCount;
  final int disabledCount;
  final bool loading;
  final VoidCallback onRefresh;
  final VoidCallback onResetFilters;
  final ValueChanged<String> onFilterRole;
  final VoidCallback onFilterDisabled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 1200;
        final refreshBtn = Material(
          color: ReviewHudColors.surface,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            onTap: loading ? null : onRefresh,
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: ReviewHudColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.refresh_rounded,
                    size: 15,
                    color: ReviewHudColors.cyan,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    AccountStrings.refresh,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                      color: ReviewHudColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        final banner = ClipPath(
          clipper: const _AccountBannerClipper(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x3800AEFF), Color(0xEB07162E)],
              ),
              border: Border.all(color: ReviewHudColors.borderStrong),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TRUNG TÂM QUẢN LÝ NGƯỜI DÙNG',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontSize: compact ? 12.5 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Color(0x8C00E5FF), blurRadius: 14),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'IDENTITY DIRECTORY · HỒ SƠ KHÁCH HÀNG, TÀI XẾ & KIỂM SOÁT',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 1.0,
                    color: ReviewHudColors.cyan.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        );

        final kpis = Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.end,
          children: [
            _AccountKpiChip(
              value: '$totalCount',
              label: 'Hiển thị',
              color: ReviewHudColors.cyan,
              onTap: onResetFilters,
            ),
            _AccountKpiChip(
              value: '$customerCount',
              label: 'Khách',
              color: ReviewHudColors.blue,
              onTap: () => onFilterRole('customer'),
            ),
            _AccountKpiChip(
              value: '$driverCount',
              label: 'Tài xế',
              color: ReviewHudColors.amber,
              onTap: () => onFilterRole('driver'),
            ),
            _AccountKpiChip(
              value: '$disabledCount',
              label: 'Đang khóa',
              color: disabledCount > 0
                  ? ReviewHudColors.red
                  : ReviewHudColors.emerald,
              onTap: onFilterDisabled,
            ),
          ],
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  refreshBtn,
                  const SizedBox(width: 8),
                  Expanded(child: Center(child: banner)),
                ],
              ),
              const SizedBox(height: 8),
              kpis,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            refreshBtn,
            const SizedBox(width: 12),
            Expanded(child: Center(child: banner)),
            const SizedBox(width: 12),
            kpis,
          ],
        );
      },
    ),
  );
}

class _AccountKpiChip extends StatelessWidget {
  const _AccountKpiChip({
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color.withValues(alpha: 0.12),
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: AppTextStyles.mono.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  letterSpacing: 0,
                  color: ReviewHudColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AccountBannerClipper extends CustomClipper<Path> {
  const _AccountBannerClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(14, 0)
    ..lineTo(size.width - 14, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Bộ lọc tìm kiếm & phân loại Dark HUD cho CSKH tab Người dùng.
/// Giữ nguyên `PopupMenuButton` và tooltip để tương thích với các kiểm thử hiện có.
class AccountHudFilters extends StatelessWidget {
  const AccountHudFilters({
    required this.controller,
    required this.searchController,
    super.key,
  });

  final AccountDirectoryController controller;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    final hasActiveFilters =
        controller.role != null ||
        controller.customerType != null ||
        controller.disabledOnly ||
        controller.search.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          maxLength: 120,
          style: AppTextStyles.bodyMedium.copyWith(
            color: ReviewHudColors.text,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: AccountStrings.search,
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: ReviewHudColors.cyan,
            ),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: ReviewHudColors.textMuted,
                    ),
                    onPressed: () {
                      searchController.clear();
                      controller.filter(query: '');
                    },
                  ),
            counterText: '',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
          onChanged: (value) => controller.filter(query: value),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _HudCompactMenu<String>(
              tooltip: 'Vai trò',
              icon: Icons.badge_outlined,
              value: controller.role ?? '',
              active: controller.role != null,
              choices: {
                '': 'Mọi vai trò',
                for (final role in ['customer', 'driver'])
                  role: AccountStrings.role(role),
              },
              onSelected: (value) => controller.filter(roleValue: value),
            ),
            _HudCompactMenu<bool>(
              tooltip: 'Trạng thái tài khoản',
              icon: controller.disabledOnly
                  ? Icons.lock_rounded
                  : Icons.verified_user_outlined,
              value: controller.disabledOnly,
              active: controller.disabledOnly,
              activeColor: ReviewHudColors.red,
              choices: const {
                false: 'Mọi trạng thái',
                true: AccountStrings.disabledOnly,
              },
              onSelected: (value) => controller.filter(disabled: value),
            ),
            if (controller.role == null || controller.role == 'customer')
              _HudCompactMenu<String>(
                tooltip: AccountStrings.customerKind,
                icon: Icons.storefront_outlined,
                value: controller.customerType ?? '',
                active: controller.customerType != null,
                activeColor: ReviewHudColors.violet,
                choices: {
                  '': AccountStrings.allCustomers,
                  for (final kind in ['individual', 'business', 'unclassified'])
                    kind: AccountStrings.customerKindLabel(kind),
                },
                onSelected: (value) =>
                    controller.filter(customerTypeValue: value),
              ),
            if (hasActiveFilters)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    searchController.clear();
                    controller.filter(
                      query: '',
                      roleValue: '',
                      customerTypeValue: '',
                      disabled: false,
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.filter_alt_off_rounded,
                          size: 14,
                          color: ReviewHudColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Đặt lại',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            letterSpacing: 0,
                            color: ReviewHudColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HudCompactMenu<T> extends StatelessWidget {
  const _HudCompactMenu({
    required this.tooltip,
    required this.icon,
    required this.value,
    required this.active,
    required this.choices,
    required this.onSelected,
    this.activeColor = ReviewHudColors.cyan,
  });

  final String tooltip;
  final IconData icon;
  final T value;
  final bool active;
  final Map<T, String> choices;
  final ValueChanged<T> onSelected;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final label = choices[value] ?? '';
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: value,
      color: ReviewHudColors.surfaceStrong,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: ReviewHudColors.borderStrong),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final entry in choices.entries)
          PopupMenuItem<T>(
            value: entry.key,
            child: Row(
              children: [
                if (entry.key == value)
                  Icon(Icons.check_rounded, size: 15, color: activeColor)
                else
                  const SizedBox(width: 15),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    entry.value,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: entry.key == value
                          ? activeColor
                          : ReviewHudColors.text,
                      fontWeight: entry.key == value
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.16)
              : ReviewHudColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.7)
                : ReviewHudColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? activeColor : ReviewHudColors.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11.5,
                  letterSpacing: 0,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? activeColor : ReviewHudColors.text,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: active ? activeColor : ReviewHudColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dòng tài khoản người dùng dạng Command Center HUD cho cột danh sách bên trái.
class AccountHudRow extends StatelessWidget {
  const AccountHudRow({
    required this.account,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final StaffAccount account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roleColor = accountRoleHudColor(account.role);
    final statusColor = account.disabled
        ? ReviewHudColors.red
        : ReviewHudColors.emerald;
    final contact = account.phone?.isNotEmpty == true
        ? account.phone!
        : account.email?.isNotEmpty == true
        ? account.email!
        : AccountStrings.missing;
    final displayName = account.name.isEmpty
        ? AccountStrings.missing
        : account.name;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: selected
            ? const Color(0x2800E5FF)
            : ReviewHudColors.surfaceSubtle.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          hoverColor: const Color(0x1800E5FF),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected
                    ? ReviewHudColors.cyan.withValues(alpha: 0.85)
                    : account.disabled
                    ? ReviewHudColors.red.withValues(alpha: 0.35)
                    : ReviewHudColors.border,
                width: selected ? 1.2 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: ReviewHudColors.cyan.withValues(alpha: 0.16),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 3.5,
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(5),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: roleColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: roleColor.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Icon(
                                  accountRoleIcon(account),
                                  size: 17,
                                  color: roleColor,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.labelMedium.copyWith(
                                        color: ReviewHudColors.text,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      contact,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.mono.copyWith(
                                        fontSize: 11,
                                        color: ReviewHudColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              _StatusBadge(
                                disabled: account.disabled,
                                color: statusColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MiniHudPill(
                                label: AccountStrings.role(account.role),
                                color: roleColor,
                              ),
                              if (account.role == 'customer' &&
                                  account.customerType != null)
                                _MiniHudPill(
                                  label: AccountStrings.customerKindLabel(
                                    account.customerType,
                                  ),
                                  color: account.customerType == 'business'
                                      ? ReviewHudColors.violet
                                      : ReviewHudColors.blue,
                                ),
                              if (account.businessName?.isNotEmpty == true)
                                Text(
                                  account.businessName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontSize: 11,
                                    color: ReviewHudColors.textSecondary,
                                  ),
                                ),
                              if (account.activeOrders > 0)
                                _MiniHudPill(
                                  label: AccountStrings.activeOrders(
                                    account.activeOrders,
                                  ),
                                  color: ReviewHudColors.amber,
                                ),
                              if (account.disabled)
                                Text(
                                  AccountUi.until(account.disabledUntil),
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 10.5,
                                    color: ReviewHudColors.red.withValues(
                                      alpha: 0.9,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.disabled, required this.color});

  final bool disabled;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: color.withValues(alpha: 0.55)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          disabled ? Icons.lock_rounded : Icons.check_circle_outline_rounded,
          size: 12,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          disabled ? AccountStrings.disabledOnly : AccountStrings.enabled,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 10.5,
            letterSpacing: 0,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class _MiniHudPill extends StatelessWidget {
  const _MiniHudPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSmall.copyWith(
        fontSize: 10.5,
        letterSpacing: 0,
        color: color,
      ),
    ),
  );
}
