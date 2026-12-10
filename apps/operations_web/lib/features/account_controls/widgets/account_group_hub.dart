import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/account_strings.dart';
import '../models/staff_account.dart';

/// 4 nhóm người dùng chính trong khu vực quản lý tài khoản CSKH.
enum AccountUserGroup { individual, business, unclassified, driver }

extension AccountUserGroupMeta on AccountUserGroup {
  String get title => switch (this) {
    AccountUserGroup.individual => 'Khách cá nhân',
    AccountUserGroup.business => 'Doanh nghiệp / shop',
    AccountUserGroup.unclassified => 'Chưa phân loại',
    AccountUserGroup.driver => 'Tài xế vận hành',
  };

  String get shortCode => switch (this) {
    AccountUserGroup.individual => 'INDIVIDUAL',
    AccountUserGroup.business => 'BUSINESS',
    AccountUserGroup.unclassified => 'LEGACY / UNSET',
    AccountUserGroup.driver => 'DRIVER FLEET',
  };

  String get subtitle => switch (this) {
    AccountUserGroup.individual => 'Khách hàng đặt đơn lẻ & tiêu dùng cá nhân',
    AccountUserGroup.business => 'Chủ shop, tài khoản doanh nghiệp & ví chính',
    AccountUserGroup.unclassified =>
      'Tài khoản khách hàng cũ chưa chọn phân loại (customer_type trống)',
    AccountUserGroup.driver =>
      'Tài xế giao nhận, theo dõi KYC & trạng thái khóa',
  };

  IconData get icon => switch (this) {
    AccountUserGroup.individual => Icons.person_rounded,
    AccountUserGroup.business => Icons.storefront_rounded,
    AccountUserGroup.unclassified => Icons.manage_accounts_rounded,
    AccountUserGroup.driver => Icons.two_wheeler_rounded,
  };

  Color get color => switch (this) {
    AccountUserGroup.individual => SupportWorkColors.cyan,
    AccountUserGroup.business => SupportWorkColors.success,
    AccountUserGroup.unclassified => const Color(0xFF7C3AED),
    AccountUserGroup.driver => SupportWorkColors.warning,
  };

  Color get softColor => switch (this) {
    AccountUserGroup.individual => SupportWorkColors.cyanSoft,
    AccountUserGroup.business => SupportWorkColors.successSoft,
    AccountUserGroup.unclassified => const Color(0xFFF3E8FF),
    AccountUserGroup.driver => SupportWorkColors.warningSoft,
  };

  Color get borderColor => switch (this) {
    AccountUserGroup.individual => SupportWorkColors.cyanBorder,
    AccountUserGroup.business => SupportWorkColors.successBorder,
    AccountUserGroup.unclassified => const Color(0xFFD8B4FE),
    AccountUserGroup.driver => SupportWorkColors.warningBorder,
  };

  Key get nodeKey => Key('account-group-node-$name');

  bool matches(StaffAccount account) => switch (this) {
    AccountUserGroup.individual =>
      account.role == 'customer' && account.customerType == 'individual',
    AccountUserGroup.business =>
      account.role == 'customer' && account.customerType == 'business',
    AccountUserGroup.unclassified =>
      account.role == 'customer' &&
          account.customerType != 'individual' &&
          account.customerType != 'business',
    AccountUserGroup.driver => account.role == 'driver',
  };

  bool isServerFiltered({
    required String? activeRole,
    required String? activeCustomerType,
  }) => switch (this) {
    AccountUserGroup.individual => activeCustomerType == 'individual',
    AccountUserGroup.business => activeCustomerType == 'business',
    AccountUserGroup.unclassified => activeCustomerType == 'unclassified',
    AccountUserGroup.driver => activeRole == 'driver',
  };
}

class AccountGroupStats {
  const AccountGroupStats({
    required this.group,
    required this.members,
    required this.activeCount,
    required this.disabledCount,
    required this.activeOrdersCount,
    required this.withActiveOrdersCount,
  });

  final AccountUserGroup group;
  final List<StaffAccount> members;
  final int activeCount;
  final int disabledCount;
  final int activeOrdersCount;
  final int withActiveOrdersCount;

  int get total => members.length;

  static Map<AccountUserGroup, AccountGroupStats> compute(
    List<StaffAccount> accounts,
  ) {
    final map = <AccountUserGroup, AccountGroupStats>{};
    for (final group in AccountUserGroup.values) {
      final members = accounts.where(group.matches).toList()
        ..sort((a, b) {
          if (a.disabled != b.disabled) return a.disabled ? -1 : 1;
          final orderDiff = b.activeOrders.compareTo(a.activeOrders);
          if (orderDiff != 0) return orderDiff;
          return a.name.compareTo(b.name);
        });
      map[group] = AccountGroupStats(
        group: group,
        members: members,
        activeCount: members.where((m) => !m.disabled).length,
        disabledCount: members.where((m) => m.disabled).length,
        activeOrdersCount: members.fold<int>(0, (s, m) => s + m.activeOrders),
        withActiveOrdersCount: members.where((m) => m.activeOrders > 0).length,
      );
    }
    return map;
  }
}

/// Lưới thẻ phân bổ 4 nhóm người dùng sạch, rõ ràng theo Light Operations UI.
class AccountGroupHubCanvas extends StatelessWidget {
  const AccountGroupHubCanvas({
    required this.totalAccounts,
    required this.activeAccounts,
    required this.statsByGroup,
    required this.selectedGroup,
    required this.activeRole,
    required this.activeCustomerType,
    required this.onSelectGroup,
    super.key,
  });

  final int totalAccounts;
  final int activeAccounts;
  final Map<AccountUserGroup, AccountGroupStats> statsByGroup;
  final AccountUserGroup? selectedGroup;
  final String? activeRole;
  final String? activeCustomerType;
  final ValueChanged<AccountUserGroup> onSelectGroup;

  @override
  Widget build(BuildContext context) {
    final activeRatio = totalAccounts == 0
        ? 0.0
        : (activeAccounts / totalAccounts).clamp(0.0, 1.0);
    final activePct = (activeRatio * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pie_chart_outline_rounded,
                size: 16,
                color: SupportWorkColors.cyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Phân bổ 4 nhóm tài khoản trên trang hiện tại',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SupportWorkTag(
                label: '$totalAccounts TK · $activePct% hoạt động',
                foreground: SupportWorkColors.cyan,
                background: SupportWorkColors.cyanSoft,
                border: SupportWorkColors.cyanBorder,
                mono: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: SupportWorkRadius.pillBorder,
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  if (totalAccounts == 0)
                    Expanded(
                      child: Container(color: SupportWorkColors.border),
                    )
                  else
                    for (final group in AccountUserGroup.values)
                      if ((statsByGroup[group]?.total ?? 0) > 0)
                        Expanded(
                          flex: statsByGroup[group]!.total,
                          child: Container(color: group.color),
                        ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 420;
              Widget cardFor(AccountUserGroup group) => _GroupOverviewCard(
                key: group.nodeKey,
                stats: statsByGroup[group]!,
                totalLoaded: totalAccounts,
                selected: selectedGroup == group,
                serverFiltered: group.isServerFiltered(
                  activeRole: activeRole,
                  activeCustomerType: activeCustomerType,
                ),
                onTap: () => onSelectGroup(group),
              );

              if (!twoColumns) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < AccountUserGroup.values.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      cardFor(AccountUserGroup.values[i]),
                    ],
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cardFor(AccountUserGroup.individual)),
                      const SizedBox(width: 10),
                      Expanded(child: cardFor(AccountUserGroup.business)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cardFor(AccountUserGroup.unclassified)),
                      const SizedBox(width: 10),
                      Expanded(child: cardFor(AccountUserGroup.driver)),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GroupOverviewCard extends StatelessWidget {
  const _GroupOverviewCard({
    required this.stats,
    required this.totalLoaded,
    required this.selected,
    required this.serverFiltered,
    required this.onTap,
    super.key,
  });

  final AccountGroupStats stats;
  final int totalLoaded;
  final bool selected;
  final bool serverFiltered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final group = stats.group;
    final sharePct = totalLoaded == 0
        ? 0
        : ((stats.total / totalLoaded) * 100).round();

    return Material(
      color: selected ? SupportWorkColors.selectedRow : SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: SupportWorkRadius.modalBorder,
        hoverColor: SupportWorkColors.selectedRow,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.modalBorder,
            border: Border.all(
              color: selected
                  ? group.color
                  : serverFiltered
                  ? group.borderColor
                  : SupportWorkColors.border,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: SupportWorkColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: group.softColor,
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(color: group.borderColor),
                    ),
                    child: Icon(group.icon, size: 16, color: group.color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      group.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                    ),
                  ),
                  if (serverFiltered)
                    SupportWorkTag(
                      label: 'Đang lọc',
                      foreground: group.color,
                      background: group.softColor,
                      border: group.borderColor,
                    )
                  else
                    Text(
                      '$sharePct%',
                      style: SupportWorkText.mono(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${stats.total}',
                    style: SupportWorkText.mono(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: group.color,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'TK',
                    style: SupportWorkText.sans(
                      fontSize: 11.5,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  if (stats.disabledCount > 0)
                    SupportWorkTag(
                      label: '${stats.disabledCount} khóa',
                      foreground: SupportWorkColors.error,
                      background: SupportWorkColors.errorSoft,
                      border: SupportWorkColors.errorBorder,
                    )
                  else
                    SupportWorkTag(
                      label: '${stats.activeCount} hoạt động',
                      foreground: SupportWorkColors.success,
                      background: SupportWorkColors.successSoft,
                      border: SupportWorkColors.successBorder,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                stats.activeOrdersCount > 0
                    ? AccountStrings.activeOrders(stats.activeOrdersCount)
                    : group.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 11.5,
                  color: stats.activeOrdersCount > 0
                      ? SupportWorkColors.warning
                      : SupportWorkColors.textSecondary,
                  fontWeight: stats.activeOrdersCount > 0
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
