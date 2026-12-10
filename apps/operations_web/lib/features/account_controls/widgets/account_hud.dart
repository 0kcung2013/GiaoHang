import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/account_strings.dart';
import '../controllers/account_directory_controller.dart';
import '../models/staff_account.dart';
import '../utils/account_ui.dart';

/// Màu vai trò cho Dark HUD (dùng bởi Admin view).
Color accountRoleHudColor(String role) => switch (role) {
  'customer' => ReviewHudColors.cyan,
  'driver' => ReviewHudColors.amber,
  'support' => ReviewHudColors.violet,
  'admin' => ReviewHudColors.blue,
  _ => ReviewHudColors.cyan,
};

/// Bảng màu ngữ nghĩa sáng (foreground / background / border) theo vai trò cho CSKH Light UI.
({Color fg, Color bg, Color border}) accountRoleLightPalette(String role) =>
    switch (role) {
      'customer' => (
        fg: SupportWorkColors.cyan,
        bg: SupportWorkColors.cyanSoft,
        border: SupportWorkColors.cyanBorder,
      ),
      'driver' => (
        fg: SupportWorkColors.warning,
        bg: SupportWorkColors.warningSoft,
        border: SupportWorkColors.warningBorder,
      ),
      'support' => (
        fg: const Color(0xFF7C3AED),
        bg: const Color(0xFFF3E8FF),
        border: const Color(0xFFD8B4FE),
      ),
      'admin' => (
        fg: const Color(0xFF2563EB),
        bg: const Color(0xFFDBEAFE),
        border: const Color(0xFF93C5FD),
      ),
      _ => (
        fg: SupportWorkColors.cyan,
        bg: SupportWorkColors.cyanSoft,
        border: SupportWorkColors.cyanBorder,
      ),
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

/// Thanh tiêu đề Light Operations cho tab Người dùng CSKH (`/support-accounts`).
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
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 1080;

          final titleBlock = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: SupportWorkColors.cyanSoft,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.cyanBorder),
                ),
                child: const Icon(
                  Icons.people_alt_outlined,
                  size: 19,
                  color: SupportWorkColors.cyan,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TRUNG TÂM QUẢN LÝ NGƯỜI DÙNG',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: compact ? 13.5 : 15,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hồ sơ khách hàng, tài xế & kiểm soát tài khoản',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final refreshBtn = OutlinedButton.icon(
            onPressed: loading ? null : onRefresh,
            style: OutlinedButton.styleFrom(
              foregroundColor: SupportWorkColors.text,
              backgroundColor: SupportWorkColors.panel,
              side: const BorderSide(color: SupportWorkColors.borderStrong),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(36, 36),
              shape: const RoundedRectangleBorder(
                borderRadius: SupportWorkRadius.controlBorder,
              ),
            ),
            icon: const Icon(
              Icons.refresh_rounded,
              size: 16,
              color: SupportWorkColors.cyan,
            ),
            label: Text(
              AccountStrings.refresh,
              style: SupportWorkText.sans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.text,
              ),
            ),
          );

          final kpis = Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: compact ? WrapAlignment.start : WrapAlignment.end,
            children: [
              _AccountKpiChip(
                value: '$totalCount',
                label: 'Hiển thị',
                fg: SupportWorkColors.cyan,
                bg: SupportWorkColors.cyanSoft,
                border: SupportWorkColors.cyanBorder,
                onTap: onResetFilters,
              ),
              _AccountKpiChip(
                value: '$customerCount',
                label: 'Khách',
                fg: const Color(0xFF2563EB),
                bg: const Color(0xFFDBEAFE),
                border: const Color(0xFF93C5FD),
                onTap: () => onFilterRole('customer'),
              ),
              _AccountKpiChip(
                value: '$driverCount',
                label: 'Tài xế',
                fg: SupportWorkColors.warning,
                bg: SupportWorkColors.warningSoft,
                border: SupportWorkColors.warningBorder,
                onTap: () => onFilterRole('driver'),
              ),
              _AccountKpiChip(
                value: '$disabledCount',
                label: 'Đang khóa',
                fg: disabledCount > 0
                    ? SupportWorkColors.error
                    : SupportWorkColors.success,
                bg: disabledCount > 0
                    ? SupportWorkColors.errorSoft
                    : SupportWorkColors.successSoft,
                border: disabledCount > 0
                    ? SupportWorkColors.errorBorder
                    : SupportWorkColors.successBorder,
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
                    Expanded(child: titleBlock),
                    const SizedBox(width: 8),
                    refreshBtn,
                  ],
                ),
                const SizedBox(height: 10),
                kpis,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 12),
              kpis,
              const SizedBox(width: 10),
              refreshBtn,
            ],
          );
        },
      ),
    ),
  );
}

class _AccountKpiChip extends StatelessWidget {
  const _AccountKpiChip({
    required this.value,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    required this.onTap,
  });

  final String value;
  final String label;
  final Color fg;
  final Color bg;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: bg,
    borderRadius: SupportWorkRadius.controlBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.controlBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: SupportWorkText.mono(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Bộ lọc tìm kiếm & phân loại giao diện sáng cho CSKH tab Người dùng.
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
          style: SupportWorkText.sans(
            fontSize: 13.5,
            color: SupportWorkColors.text,
          ),
          decoration: InputDecoration(
            hintText: AccountStrings.search,
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: SupportWorkColors.textMuted,
            ),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: SupportWorkColors.textMuted,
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
              activeColor: SupportWorkColors.error,
              activeBg: SupportWorkColors.errorSoft,
              activeBorder: SupportWorkColors.errorBorder,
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
                activeColor: const Color(0xFF7C3AED),
                activeBg: const Color(0xFFF3E8FF),
                activeBorder: const Color(0xFFD8B4FE),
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
                  borderRadius: SupportWorkRadius.controlBorder,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.filter_alt_off_rounded,
                          size: 14,
                          color: SupportWorkColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Đặt lại',
                          style: SupportWorkText.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SupportWorkColors.textSecondary,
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
    this.activeColor = SupportWorkColors.cyan,
    this.activeBg = SupportWorkColors.cyanSoft,
    this.activeBorder = SupportWorkColors.cyanBorder,
  });

  final String tooltip;
  final IconData icon;
  final T value;
  final bool active;
  final Map<T, String> choices;
  final ValueChanged<T> onSelected;
  final Color activeColor;
  final Color activeBg;
  final Color activeBorder;

  @override
  Widget build(BuildContext context) {
    final label = choices[value] ?? '';
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: value,
      color: SupportWorkColors.panel,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: const Color(0x1F0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        side: BorderSide(color: SupportWorkColors.borderStrong),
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
                    style: SupportWorkText.sans(
                      fontSize: 13,
                      color: entry.key == value
                          ? activeColor
                          : SupportWorkColors.text,
                      fontWeight: entry.key == value
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeBg : SupportWorkColors.bgPage,
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(
            color: active ? activeBorder : SupportWorkColors.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? activeColor : SupportWorkColors.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? activeColor : SupportWorkColors.text,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: active ? activeColor : SupportWorkColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dòng tài khoản người dùng sạch, dễ quét cho cột danh sách bên trái.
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
    final rolePalette = accountRoleLightPalette(account.role);
    final statusColor = account.disabled
        ? SupportWorkColors.error
        : SupportWorkColors.success;
    final statusBg = account.disabled
        ? SupportWorkColors.errorSoft
        : SupportWorkColors.successSoft;
    final statusBorder = account.disabled
        ? SupportWorkColors.errorBorder
        : SupportWorkColors.successBorder;
    final contact = account.phone?.isNotEmpty == true
        ? account.phone!
        : account.email?.isNotEmpty == true
        ? account.email!
        : AccountStrings.missing;
    final displayName = account.name.isEmpty
        ? AccountStrings.missing
        : account.name;

    final compactBadgeInWrap = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final statusBadge = _StatusBadge(
      disabled: account.disabled,
      fg: statusColor,
      bg: statusBg,
      border: statusBorder,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Material(
        color: selected
            ? SupportWorkColors.selectedRow
            : SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          hoverColor: SupportWorkColors.bgPage,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: selected
                    ? SupportWorkColors.cyan
                    : account.disabled
                    ? SupportWorkColors.errorBorder
                    : SupportWorkColors.border,
                width: selected ? 1.5 : 1,
              ),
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
                        left: Radius.circular(7),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: rolePalette.bg,
                                  borderRadius: SupportWorkRadius.controlBorder,
                                  border: Border.all(color: rolePalette.border),
                                ),
                                child: Icon(
                                  accountRoleIcon(account),
                                  size: 18,
                                  color: rolePalette.fg,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SupportWorkText.sans(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: SupportWorkColors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      contact,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SupportWorkText.mono(
                                        fontSize: 11.5,
                                        color: SupportWorkColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!compactBadgeInWrap) ...[
                                const SizedBox(width: 8),
                                statusBadge,
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (compactBadgeInWrap) statusBadge,
                              SupportWorkTag(
                                label: AccountStrings.role(account.role),
                                foreground: rolePalette.fg,
                                background: rolePalette.bg,
                                border: rolePalette.border,
                              ),
                              if (account.role == 'customer' &&
                                  account.customerType != null)
                                SupportWorkTag(
                                  label: AccountStrings.customerKindLabel(
                                    account.customerType,
                                  ),
                                  foreground:
                                      account.customerType == 'business'
                                      ? const Color(0xFF7C3AED)
                                      : const Color(0xFF2563EB),
                                  background:
                                      account.customerType == 'business'
                                      ? const Color(0xFFF3E8FF)
                                      : const Color(0xFFDBEAFE),
                                  border: account.customerType == 'business'
                                      ? const Color(0xFFD8B4FE)
                                      : const Color(0xFF93C5FD),
                                ),
                              if (account.businessName?.isNotEmpty == true)
                                Text(
                                  account.businessName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SupportWorkText.sans(
                                    fontSize: 11.5,
                                    color: SupportWorkColors.textSecondary,
                                  ),
                                ),
                              if (account.activeOrders > 0)
                                SupportWorkTag(
                                  label: AccountStrings.activeOrders(
                                    account.activeOrders,
                                  ),
                                  foreground: SupportWorkColors.warning,
                                  background: SupportWorkColors.warningSoft,
                                  border: SupportWorkColors.warningBorder,
                                ),
                              if (account.disabled)
                                Text(
                                  AccountUi.until(account.disabledUntil),
                                  style: SupportWorkText.mono(
                                    fontSize: 11,
                                    color: SupportWorkColors.error,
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
  const _StatusBadge({
    required this.disabled,
    required this.fg,
    required this.bg,
    required this.border,
  });

  final bool disabled;
  final Color fg;
  final Color bg;
  final Color border;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: SupportWorkRadius.pillBorder,
      border: Border.all(color: border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          disabled ? Icons.lock_rounded : Icons.check_circle_outline_rounded,
          size: 12,
          color: fg,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            disabled ? AccountStrings.disabledOnly : AccountStrings.enabled,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SupportWorkText.sans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ],
    ),
  );
}
