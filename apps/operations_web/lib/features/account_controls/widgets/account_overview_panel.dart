import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/account_strings.dart';
import '../models/staff_account.dart';
import '../utils/account_ui.dart';
import 'account_group_hub.dart';
import 'account_hud.dart';

/// Bảng tổng quan người dùng gồm 4 thẻ nhóm tương tác và danh sách cần lưu ý
/// hiển thị ở cột phải desktop khi chưa chọn một tài khoản cụ thể.
class AccountOverviewPanel extends StatefulWidget {
  const AccountOverviewPanel({
    required this.accounts,
    required this.activeRole,
    required this.activeCustomerType,
    required this.disabledOnly,
    required this.onFilterDisabled,
    required this.onFilterRole,
    required this.onFilterCustomerType,
    required this.onOpenAccount,
    super.key,
  });

  final List<StaffAccount> accounts;
  final String? activeRole;
  final String? activeCustomerType;
  final bool disabledOnly;
  final ValueChanged<bool> onFilterDisabled;
  final ValueChanged<String> onFilterRole;
  final ValueChanged<String> onFilterCustomerType;
  final ValueChanged<StaffAccount> onOpenAccount;

  @override
  State<AccountOverviewPanel> createState() => _AccountOverviewPanelState();
}

class _AccountOverviewPanelState extends State<AccountOverviewPanel> {
  AccountUserGroup? _selectedGroup;

  @override
  void initState() {
    super.initState();
    _selectedGroup = _groupFromFilter(
      widget.activeRole,
      widget.activeCustomerType,
    );
  }

  @override
  void didUpdateWidget(covariant AccountOverviewPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeRole != widget.activeRole ||
        oldWidget.activeCustomerType != widget.activeCustomerType) {
      final filtered = _groupFromFilter(
        widget.activeRole,
        widget.activeCustomerType,
      );
      if (filtered != null) {
        _selectedGroup = filtered;
      }
    }
  }

  AccountUserGroup? _groupFromFilter(String? role, String? customerType) {
    if (role == 'driver') return AccountUserGroup.driver;
    if (customerType == 'individual') return AccountUserGroup.individual;
    if (customerType == 'business') return AccountUserGroup.business;
    if (customerType == 'unclassified') return AccountUserGroup.unclassified;
    return null;
  }

  void _toggleGroup(AccountUserGroup group) {
    setState(() {
      _selectedGroup = _selectedGroup == group ? null : group;
    });
  }

  void _applyServerFilter(AccountUserGroup group, {required bool clear}) {
    if (clear) {
      widget.onFilterRole('');
      return;
    }
    switch (group) {
      case AccountUserGroup.individual:
        widget.onFilterCustomerType('individual');
      case AccountUserGroup.business:
        widget.onFilterCustomerType('business');
      case AccountUserGroup.unclassified:
        widget.onFilterCustomerType('unclassified');
      case AccountUserGroup.driver:
        widget.onFilterRole('driver');
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.accounts;
    final total = accounts.length;
    final activeCount = accounts.where((a) => !a.disabled).length;
    final disabledCount = total - activeCount;
    final totalActiveOrders = accounts.fold<int>(
      0,
      (sum, a) => sum + a.activeOrders,
    );
    final withActiveOrdersCount = accounts
        .where((a) => a.activeOrders > 0)
        .length;
    final statsByGroup = AccountGroupStats.compute(accounts);
    final selectedGroup = _selectedGroup;

    final watchList = [...accounts]
      ..sort((a, b) {
        int score(StaffAccount item) {
          if (item.disabled && item.activeOrders > 0) return 0;
          if (item.disabled) return 1;
          if (item.activeOrders > 0) return 2;
          if (item.customerType == 'business') return 3;
          return 4;
        }

        final diff = score(a).compareTo(score(b));
        if (diff != 0) return diff;
        final orderDiff = b.activeOrders.compareTo(a.activeOrders);
        if (orderDiff != 0) return orderDiff;
        return a.name.compareTo(b.name);
      });

    return SingleChildScrollView(
      key: const Key('account-overview-panel'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TỔNG QUAN DANH BẠ NGƯỜI DÙNG',
                  style: SupportWorkText.sans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
              if (selectedGroup != null)
                TextButton.icon(
                  onPressed: () => setState(() => _selectedGroup = null),
                  icon: const Icon(Icons.grid_view_rounded, size: 15),
                  label: const Text('Tổng hợp 4 nhóm'),
                )
              else
                SupportWorkTag(
                  label: '$total tài khoản · 4 nhóm',
                  foreground: SupportWorkColors.cyan,
                  background: SupportWorkColors.cyanSoft,
                  border: SupportWorkColors.cyanBorder,
                  mono: true,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            selectedGroup == null
                ? 'Nhấn trực tiếp vào 1 trong 4 nhóm bên dưới để xem chi tiết số liệu và thành viên của nhóm đó.'
                : 'Đang xem chi tiết nhóm ${selectedGroup.title}. Nhấn lại thẻ hoặc chọn nhóm khác để chuyển nhanh.',
            style: SupportWorkText.sans(
              fontSize: 12.5,
              color: SupportWorkColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          AccountGroupHubCanvas(
            totalAccounts: total,
            activeAccounts: activeCount,
            statsByGroup: statsByGroup,
            selectedGroup: selectedGroup,
            activeRole: widget.activeRole,
            activeCustomerType: widget.activeCustomerType,
            onSelectGroup: _toggleGroup,
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: supportWorkMotion(context, 180),
            switchInCurve: Curves.easeOutCubic,
            child: selectedGroup != null
                ? _SelectedGroupDetailPanel(
                    key: ValueKey('group-detail-${selectedGroup.name}'),
                    stats: statsByGroup[selectedGroup]!,
                    totalLoaded: total,
                    disabledOnly: widget.disabledOnly,
                    serverFiltered: selectedGroup.isServerFiltered(
                      activeRole: widget.activeRole,
                      activeCustomerType: widget.activeCustomerType,
                    ),
                    onApplyServerFilter: (clear) =>
                        _applyServerFilter(selectedGroup, clear: clear),
                    onFilterDisabled: widget.onFilterDisabled,
                    onOpenAccount: widget.onOpenAccount,
                    onCloseGroup: () => setState(() => _selectedGroup = null),
                  )
                : _OverallSummaryPanel(
                    key: const ValueKey('group-overall-summary'),
                    total: total,
                    activeCount: activeCount,
                    disabledCount: disabledCount,
                    withActiveOrdersCount: withActiveOrdersCount,
                    totalActiveOrders: totalActiveOrders,
                    disabledOnly: widget.disabledOnly,
                    topWatch: watchList.take(4).toList(),
                    onFilterDisabled: widget.onFilterDisabled,
                    onOpenAccount: widget.onOpenAccount,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Bảng chi tiết nhóm hiển thị ngay khi người dùng ấn vào 1 trong 4 thẻ nhóm.
class _SelectedGroupDetailPanel extends StatelessWidget {
  const _SelectedGroupDetailPanel({
    required this.stats,
    required this.totalLoaded,
    required this.disabledOnly,
    required this.serverFiltered,
    required this.onApplyServerFilter,
    required this.onFilterDisabled,
    required this.onOpenAccount,
    required this.onCloseGroup,
    super.key,
  });

  final AccountGroupStats stats;
  final int totalLoaded;
  final bool disabledOnly;
  final bool serverFiltered;
  final ValueChanged<bool> onApplyServerFilter;
  final ValueChanged<bool> onFilterDisabled;
  final ValueChanged<StaffAccount> onOpenAccount;
  final VoidCallback onCloseGroup;

  @override
  Widget build(BuildContext context) {
    final group = stats.group;
    final color = group.color;
    final sharePct = totalLoaded == 0
        ? 0
        : ((stats.total / totalLoaded) * 100).round();
    final activeRatio = stats.total == 0
        ? 0.0
        : (stats.activeCount / stats.total).clamp(0.0, 1.0);
    final activePct = (activeRatio * 100).round();

    return Container(
      key: const Key('account-group-detail-panel'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: group.borderColor, width: 1.2),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: group.softColor,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: group.borderColor),
                ),
                child: Icon(group.icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'CHI TIẾT NHÓM · ${group.title.toUpperCase()}',
                          style: SupportWorkText.sans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        SupportWorkTag(
                          label: '$sharePct% tổng trang',
                          foreground: color,
                          background: group.softColor,
                          border: group.borderColor,
                          mono: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      group.subtitle,
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const Key('account-group-server-filter'),
                    onPressed: () => onApplyServerFilter(serverFiltered),
                    icon: Icon(
                      serverFiltered
                          ? Icons.filter_alt_off_rounded
                          : Icons.filter_alt_rounded,
                      size: 15,
                    ),
                    label: Text(
                      serverFiltered ? 'Bỏ lọc nhóm' : 'Lọc toàn hệ thống',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: serverFiltered
                          ? SupportWorkColors.warning
                          : color,
                      backgroundColor: serverFiltered
                          ? SupportWorkColors.warningSoft
                          : group.softColor,
                      side: BorderSide(
                        color: serverFiltered
                            ? SupportWorkColors.warningBorder
                            : group.borderColor,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      textStyle: SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng chi tiết nhóm',
                    onPressed: onCloseGroup,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final metrics = [
                _MetricMiniBox(
                  label: 'Tài khoản',
                  value: '${stats.total}',
                  color: color,
                ),
                _MetricMiniBox(
                  label: 'Hoạt động',
                  value: '${stats.activeCount} ($activePct%)',
                  color: SupportWorkColors.success,
                ),
                _MetricMiniBox(
                  label: 'Đang khóa',
                  value: '${stats.disabledCount}',
                  color: stats.disabledCount > 0
                      ? SupportWorkColors.error
                      : SupportWorkColors.textSecondary,
                ),
                _MetricMiniBox(
                  label: 'Đơn đang xử lý',
                  value: '${stats.activeOrdersCount}',
                  color: SupportWorkColors.warning,
                ),
              ];
              if (constraints.maxWidth < 480) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in metrics) SizedBox(width: 150, child: m),
                  ],
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < metrics.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: metrics[i]),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Tỷ lệ sức khỏe nhóm',
                style: SupportWorkText.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${stats.activeCount} hoạt động · ${stats.disabledCount} vô hiệu hóa',
                style: SupportWorkText.mono(
                  fontSize: 11,
                  color: SupportWorkColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: SupportWorkRadius.pillBorder,
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  if (stats.total == 0)
                    Expanded(child: Container(color: SupportWorkColors.border))
                  else ...[
                    if (stats.activeCount > 0)
                      Expanded(
                        flex: stats.activeCount,
                        child: Container(color: SupportWorkColors.success),
                      ),
                    if (stats.disabledCount > 0)
                      Expanded(
                        flex: stats.disabledCount,
                        child: Container(color: SupportWorkColors.error),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: SupportWorkColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'THÀNH VIÊN TRONG NHÓM (${stats.members.length})',
                  style: SupportWorkText.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
              if (disabledOnly)
                TextButton(
                  onPressed: () => onFilterDisabled(false),
                  child: const Text('Hiện cả đang hoạt động'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (stats.members.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SupportWorkColors.bgPage,
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(color: SupportWorkColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: color,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Trang hiện tại chưa có tài khoản nào thuộc nhóm ${group.title}. Nhấn "Lọc toàn hệ thống" để truy vấn trực tiếp từ máy chủ.',
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < stats.members.take(8).length; i++) ...[
                  if (i > 0)
                    const Divider(height: 10, color: SupportWorkColors.border),
                  _AccountShortcutTile(
                    account: stats.members[i],
                    onTap: () => onOpenAccount(stats.members[i]),
                  ),
                ],
                if (stats.members.length > 8)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Còn ${stats.members.length - 8} tài khoản khác trong nhóm này — nhấn "Lọc toàn hệ thống" để duyệt toàn bộ ở cột trái.',
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Bảng tóm tắt tổng thể hiển thị bên dưới 4 thẻ nhóm khi chưa chọn riêng nhóm nào.
class _OverallSummaryPanel extends StatelessWidget {
  const _OverallSummaryPanel({
    required this.total,
    required this.activeCount,
    required this.disabledCount,
    required this.withActiveOrdersCount,
    required this.totalActiveOrders,
    required this.disabledOnly,
    required this.topWatch,
    required this.onFilterDisabled,
    required this.onOpenAccount,
    super.key,
  });

  final int total;
  final int activeCount;
  final int disabledCount;
  final int withActiveOrdersCount;
  final int totalActiveOrders;
  final bool disabledOnly;
  final List<StaffAccount> topWatch;
  final ValueChanged<bool> onFilterDisabled;
  final ValueChanged<StaffAccount> onOpenAccount;

  @override
  Widget build(BuildContext context) {
    final activePct = total == 0 ? 0 : ((activeCount / total) * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final tiles = [
              _SnapshotMetricTile(
                icon: Icons.verified_user_outlined,
                label: 'Tỷ lệ hoạt động',
                value: '$activePct%',
                caption: '$activeCount/$total tài khoản khả dụng',
                color: SupportWorkColors.success,
                softColor: SupportWorkColors.successSoft,
                borderColor: SupportWorkColors.successBorder,
                onTap: () => onFilterDisabled(false),
              ),
              _SnapshotMetricTile(
                icon: Icons.lock_outline_rounded,
                label: 'Đang vô hiệu hóa',
                value: '$disabledCount',
                caption: disabledOnly
                    ? 'Đang lọc danh sách khóa'
                    : 'Nhấn để lọc tài khoản khóa',
                color: disabledCount > 0
                    ? SupportWorkColors.error
                    : SupportWorkColors.cyan,
                softColor: disabledCount > 0
                    ? SupportWorkColors.errorSoft
                    : SupportWorkColors.cyanSoft,
                borderColor: disabledCount > 0
                    ? SupportWorkColors.errorBorder
                    : SupportWorkColors.cyanBorder,
                onTap: () => onFilterDisabled(!disabledOnly),
              ),
              _SnapshotMetricTile(
                icon: Icons.local_shipping_outlined,
                label: 'Đơn đang xử lý',
                value: '$totalActiveOrders',
                caption: '$withActiveOrdersCount tài khoản đang có đơn',
                color: SupportWorkColors.warning,
                softColor: SupportWorkColors.warningSoft,
                borderColor: SupportWorkColors.warningBorder,
              ),
            ];
            if (constraints.maxWidth < 500) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    tiles[i],
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: tiles[i]),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: SupportWorkColors.panel,
            borderRadius: SupportWorkRadius.modalBorder,
            border: Border.all(color: SupportWorkColors.border),
            boxShadow: SupportWorkColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'TÀI KHOẢN CẦN LƯU Ý',
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.cyan,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Ưu tiên tài khoản đang vô hiệu hóa hoặc đang có nhiều đơn xử lý',
                style: SupportWorkText.sans(
                  fontSize: 12,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              if (topWatch.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    AccountStrings.empty,
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < topWatch.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 10,
                          color: SupportWorkColors.border,
                        ),
                      _AccountShortcutTile(
                        account: topWatch[i],
                        onTap: () => onOpenAccount(topWatch[i]),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricMiniBox extends StatelessWidget {
  const _MetricMiniBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: SupportWorkColors.bgPage,
      borderRadius: SupportWorkRadius.controlBorder,
      border: Border.all(color: SupportWorkColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            color: SupportWorkColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SupportWorkText.mono(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class _SnapshotMetricTile extends StatelessWidget {
  const _SnapshotMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
    required this.softColor,
    required this.borderColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color color;
  final Color softColor;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: SupportWorkColors.panel,
    borderRadius: SupportWorkRadius.modalBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.modalBorder,
      hoverColor: SupportWorkColors.bgPage,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.modalBorder,
          border: Border.all(color: SupportWorkColors.border),
          boxShadow: SupportWorkColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: softColor,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: borderColor),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: SupportWorkText.mono(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SupportWorkText.sans(
                fontSize: 11.5,
                color: SupportWorkColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AccountShortcutTile extends StatelessWidget {
  const _AccountShortcutTile({required this.account, required this.onTap});

  final StaffAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rolePalette = accountRoleLightPalette(account.role);
    final statusColor = account.disabled
        ? SupportWorkColors.error
        : SupportWorkColors.success;
    final displayName = account.name.isEmpty
        ? AccountStrings.missing
        : account.name;
    // Dùng chuỗi ghép để không trùng text đơn độc với danh sách cột trái.
    final compoundTitle = '$displayName · ${AccountStrings.role(account.role)}';
    final detail = account.disabled
        ? '${AccountUi.until(account.disabledUntil)}${account.reason != null ? ' · ${account.reason}' : ''}'
        : account.activeOrders > 0
        ? AccountStrings.activeOrders(account.activeOrders)
        : account.businessName?.isNotEmpty == true
        ? account.businessName!
        : (account.phone ?? account.email ?? AccountStrings.missing);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: SupportWorkRadius.controlBorder,
        hoverColor: SupportWorkColors.selectedRow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: rolePalette.bg,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: rolePalette.border),
                ),
                child: Icon(
                  accountRoleIcon(account),
                  size: 16,
                  color: rolePalette.fg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      compoundTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        color: account.disabled
                            ? SupportWorkColors.error
                            : SupportWorkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: SupportWorkColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
