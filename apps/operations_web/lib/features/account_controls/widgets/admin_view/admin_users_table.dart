import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/account_strings.dart';
import '../../models/staff_account.dart';
import '../account_hud.dart';

/// Bảng danh bạ người dùng tối giản 5 cột (NGƯỜI DÙNG | SĐT | VAI TRÒ | ĐƠN | TRẠNG THÁI)
/// không cắt mép cột trên desktop và tự co gọn thành thẻ trên màn hẹp.
class AdminUsersTable extends StatelessWidget {
  const AdminUsersTable({
    required this.accounts,
    required this.selectedId,
    required this.page,
    required this.hasMore,
    required this.loading,
    required this.failed,
    required this.onSelect,
    required this.onPageMove,
    required this.onRetry,
    super.key,
  });

  final List<StaffAccount> accounts;
  final String? selectedId;
  final int page;
  final bool hasMore, loading, failed;
  final ValueChanged<StaffAccount> onSelect;
  final ValueChanged<int> onPageMove;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xEB071428),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ReviewHudColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useCards = constraints.maxWidth < 560 || scale > 1.3;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Đầu bảng tối giản: Danh bạ + số lượng + số trang
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Danh bạ',
                        style: AppTextStyles.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ReviewHudColors.cyan.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: ReviewHudColors.cyan.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          '${accounts.length}${hasMore ? '+' : ''}',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: ReviewHudColors.cyan,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        AccountStrings.page(page + 1),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10.5,
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: ReviewHudColors.borderSubtle),
                SizedBox(
                  height: 2,
                  child: loading
                      ? const LinearProgressIndicator(
                          minHeight: 2,
                          color: ReviewHudColors.cyan,
                          backgroundColor: Colors.transparent,
                        )
                      : const SizedBox.shrink(),
                ),
                if (failed)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          AccountStrings.error,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: ReviewHudColors.red,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: loading ? null : onRetry,
                          icon: const Icon(Icons.refresh_rounded, size: 15),
                          label: const Text(AccountStrings.retry),
                        ),
                      ],
                    ),
                  )
                else if (!loading && accounts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 34,
                    ),
                    child: Center(
                      child: Text(
                        AccountStrings.empty,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                    ),
                  )
                else ...[
                  if (!useCards) _tableHeader(),
                  for (var i = 0; i < accounts.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        color: ReviewHudColors.borderSubtle,
                      ),
                    if (useCards)
                      _CompactAccountRow(
                        account: accounts[i],
                        selected: accounts[i].id == selectedId,
                        onTap: () => onSelect(accounts[i]),
                      )
                    else
                      _DesktopTableRow(
                        account: accounts[i],
                        selected: accounts[i].id == selectedId,
                        onTap: () => onSelect(accounts[i]),
                      ),
                  ],
                ],
                // Chân phân trang gọn
                const Divider(height: 1, color: ReviewHudColors.borderSubtle),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${accounts.length} mục · ${AccountStrings.page(page + 1)}',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10.5,
                          color: ReviewHudColors.textMuted,
                        ),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _PageBtn(
                            label: AccountStrings.previous,
                            enabled: !loading && page > 0,
                            onTap: () => onPageMove(-1),
                          ),
                          _PageBtn(
                            label: AccountStrings.next,
                            enabled: !loading && !failed && hasMore,
                            onTap: () => onPageMove(1),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tableHeader() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    color: const Color(0x88040D1E),
    child: Row(
      children: [
        Expanded(flex: 34, child: _colLabel('NGƯỜI DÙNG')),
        Expanded(flex: 22, child: _colLabel('SĐT')),
        Expanded(flex: 15, child: _colLabel('VAI TRÒ')),
        Expanded(
          flex: 9,
          child: Align(alignment: Alignment.center, child: _colLabel('ĐƠN')),
        ),
        Expanded(
          flex: 20,
          child: Align(
            alignment: Alignment.centerRight,
            child: _colLabel('TRẠNG THÁI'),
          ),
        ),
      ],
    ),
  );

  Widget _colLabel(String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyles.mono.copyWith(
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.7,
      color: ReviewHudColors.textMuted,
    ),
  );
}

class _DesktopTableRow extends StatelessWidget {
  const _DesktopTableRow({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final StaffAccount account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roleColor = accountRoleHudColor(account.role);
    final shortRole = _shortRole(account.role);
    final tag = _shortTag(account);

    return Material(
      color: selected
          ? ReviewHudColors.cyan.withValues(alpha: 0.10)
          : Colors.transparent,
      child: InkWell(
        key: ValueKey('admin-user-row-${account.id}'),
        onTap: onTap,
        hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: selected ? ReviewHudColors.cyan : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(
            children: [
              // Cột 1: Avatar + Tên + 1 tag siêu ngắn
              Expanded(
                flex: 34,
                child: Row(
                  children: [
                    _AvatarBadge(
                      name: account.name,
                      color: account.disabled ? ReviewHudColors.red : roleColor,
                      selected: selected,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              account.name.isEmpty
                                  ? AccountStrings.missing
                                  : account.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (tag != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: roleColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                tag,
                                style: AppTextStyles.mono.copyWith(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: roleColor,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Cột 2: SĐT monospaced gọn
              Expanded(
                flex: 22,
                child: Text(
                  account.phone?.isNotEmpty == true
                      ? account.phone!
                      : (account.email ?? '—'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 11.5,
                    color: ReviewHudColors.textSecondary,
                  ),
                ),
              ),
              // Cột 3: Vai trò 1 từ
              Expanded(
                flex: 15,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: roleColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      shortRole,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 0,
                        color: roleColor,
                      ),
                    ),
                  ),
                ),
              ),
              // Cột 4: Số đơn đang xử lý
              Expanded(
                flex: 9,
                child: Center(
                  child: account.activeOrders > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: ReviewHudColors.cyan.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${account.activeOrders}',
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: ReviewHudColors.cyan,
                            ),
                          ),
                        )
                      : Text(
                          '—',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 11,
                            color: ReviewHudColors.textMuted,
                          ),
                        ),
                ),
              ),
              // Cột 5: Trạng thái chấm màu + 1-2 từ
              Expanded(
                flex: 20,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _StatusPill(account: account),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactAccountRow extends StatelessWidget {
  const _CompactAccountRow({
    required this.account,
    required this.selected,
    required this.onTap,
  });

  final StaffAccount account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roleColor = accountRoleHudColor(account.role);
    return InkWell(
      key: ValueKey('admin-user-row-${account.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AvatarBadge(
                  name: account.name,
                  color: account.disabled ? ReviewHudColors.red : roleColor,
                  selected: selected,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    account.name.isEmpty
                        ? AccountStrings.missing
                        : account.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _shortRole(account.role),
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    color: roleColor,
                  ),
                ),
                if (account.phone?.isNotEmpty == true)
                  Text(
                    account.phone!,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                _StatusPill(account: account),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge({
    required this.name,
    required this.color,
    required this.selected,
  });

  final String name;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? color : color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        initials,
        style: AppTextStyles.mono.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: selected ? const Color(0xFF03101E) : color,
        ),
      ),
    );
  }

  static String _initials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts[parts.length - 2][0]}${parts.last[0]}'.toUpperCase();
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.account});
  final StaffAccount account;

  @override
  Widget build(BuildContext context) {
    final color = account.disabled
        ? ReviewHudColors.red
        : ReviewHudColors.emerald;
    final label = _statusText(account);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _statusText(StaffAccount a) {
    if (!a.disabled) return 'Hoạt động';
    final until = a.disabledUntil;
    if (until == null) return 'Khóa';
    final diff = until.difference(DateTime.now());
    if (diff.inDays >= 1) return 'Khóa · ${diff.inDays}n';
    if (diff.inHours >= 1) return 'Khóa · ${diff.inHours}g';
    return 'Khóa';
  }
}

class _PageBtn extends StatelessWidget {
  const _PageBtn({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: enabled ? onTap : null,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      minimumSize: Size.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      side: BorderSide(
        color: enabled
            ? ReviewHudColors.borderStrong
            : ReviewHudColors.borderSubtle,
      ),
      foregroundColor: ReviewHudColors.text,
    ),
    child: Text(label, style: const TextStyle(fontSize: 11.5)),
  );
}

String _shortRole(String role) => switch (role) {
  'customer' => 'Khách',
  'driver' => 'Tài xế',
  'support' => 'CSKH',
  'admin' => 'Admin',
  _ => role,
};

String? _shortTag(StaffAccount a) {
  if (a.role == 'customer') {
    return switch (a.customerType) {
      'business' => 'DN',
      'individual' => 'Cá nhân',
      _ => null,
    };
  }
  if (a.role == 'driver') {
    final prefix = a.id.length >= 4 ? a.id.substring(0, 4).toUpperCase() : a.id;
    return 'TX-$prefix';
  }
  return null;
}
