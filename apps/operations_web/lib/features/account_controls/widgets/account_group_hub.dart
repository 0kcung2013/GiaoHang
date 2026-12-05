import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/account_strings.dart';
import '../models/staff_account.dart';
import 'account_iso_models_painter.dart';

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
    AccountUserGroup.individual => ReviewHudColors.cyan,
    AccountUserGroup.business => ReviewHudColors.emerald,
    AccountUserGroup.unclassified => ReviewHudColors.violet,
    AccountUserGroup.driver => ReviewHudColors.amber,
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

/// Sân khấu mô hình giả lập 4D (3D isometric + chuyển động thời gian thực):
/// 4 khối mô hình 3D tương ứng 4 nhóm người dùng nối mạch năng lượng tới lõi trung tâm.
class AccountGroupHubCanvas extends StatefulWidget {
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
  State<AccountGroupHubCanvas> createState() => _AccountGroupHubCanvasState();
}

class _AccountGroupHubCanvasState extends State<AccountGroupHubCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  AccountUserGroup? _hoveredGroup;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
      value: 0.32,
    );
    // Chỉ chạy vòng lặp 4D liên tục trong ứng dụng thực; giữ pha tĩnh khi chạy
    // widget test để `pumpAndSettle()` không bị timeout.
    if (WidgetsBinding.instance is WidgetsFlutterBinding) {
      _anim.repeat();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeRatio = widget.totalAccounts == 0
        ? 0.0
        : (widget.activeAccounts / widget.totalAccounts).clamp(0.0, 1.0);
    final activePct = (activeRatio * 100).round();

    return Container(
      decoration: BoxDecoration(
        color: ReviewHudColors.bgDeep.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ReviewHudColors.borderStrong),
        boxShadow: const [
          BoxShadow(color: Color(0x2800E5FF), blurRadius: 22, spreadRadius: -4),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wideHub = constraints.maxWidth >= 620;
          if (!wideHub) {
            return _buildCompactGrid(activePct);
          }
          const stageHeight = 368.0;
          final stageSize = Size(constraints.maxWidth, stageHeight);

          return SizedBox(
            height: stageHeight,
            child: Stack(
              children: [
                // 1. Sân khấu 4D toàn cảnh (3D isometric + chuyển động hạt năng lượng)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _anim,
                    builder: (context, _) => CustomPaint(
                      painter: AccountIso4DPainter(
                        phase: _anim.value,
                        selectedGroup: widget.selectedGroup,
                        hoveredGroup: _hoveredGroup,
                        activeRatio: activeRatio,
                      ),
                    ),
                  ),
                ),
                // 2. Nhãn thông số nổi ngay dưới lõi trung tâm
                Positioned(
                  left: stageSize.width * 0.5 - 54,
                  top: stageSize.height * 0.52 + 34,
                  width: 108,
                  child: IgnorePointer(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xE6040E20),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  (widget.selectedGroup?.color ??
                                          ReviewHudColors.cyan)
                                      .withValues(alpha: 0.65),
                            ),
                          ),
                          child: Text(
                            '${widget.totalAccounts} TK · $activePct%',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // 3. Nhãn trạng thái 4D nhỏ ở góc trên giữa
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC040D1E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ReviewHudColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: ReviewHudColors.emerald,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '4D DIGITAL TWIN · MÔ HÌNH 4 NHÓM NGƯỜI DÙNG',
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 9.5,
                                letterSpacing: 0.8,
                                color: ReviewHudColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // 4. Vùng tương tác + thẻ callout nổi bám sát 4 bệ mô hình 3D
                for (final group in AccountUserGroup.values)
                  ..._buildInteractiveModelZone(group, stageSize),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildInteractiveModelZone(
    AccountUserGroup group,
    Size stageSize,
  ) {
    final pos = accountGroupPlatformCenter(group, stageSize);
    final stats = widget.statsByGroup[group]!;
    final isSelected = widget.selectedGroup == group;
    final isHovered = _hoveredGroup == group;
    final isFiltered = group.isServerFiltered(
      activeRole: widget.activeRole,
      activeCustomerType: widget.activeCustomerType,
    );
    final isLeftSide =
        group == AccountUserGroup.individual ||
        group == AccountUserGroup.unclassified;
    final cardWidth = accountGroupCalloutWidth(stageSize);

    // Đặt thẻ callout gọn sát mép ngoài bệ 3D, kết nối bằng đường chỉ dẫn neon
    final double left = isLeftSide ? 10.0 : stageSize.width - cardWidth - 10.0;
    final double top = (pos.dy - 46).clamp(32.0, stageSize.height - 96.0);

    return [
      // Hitbox bao quanh chính mô hình 3D isometric (nhấn thẳng vào mô hình để chọn)
      Positioned(
        left: pos.dx - kAccountIsoPadRx - 6,
        top: pos.dy - 54,
        width: (kAccountIsoPadRx + 6) * 2,
        height: 100,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hoveredGroup = group),
          onExit: (_) {
            if (_hoveredGroup == group) {
              setState(() => _hoveredGroup = null);
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => widget.onSelectGroup(group),
          ),
        ),
      ),
      // Thẻ HUD callout nổi (giống các bảng chú thích trong ảnh mẫu)
      Positioned(
        left: left,
        top: top,
        width: cardWidth,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hoveredGroup = group),
          onExit: (_) {
            if (_hoveredGroup == group) {
              setState(() => _hoveredGroup = null);
            }
          },
          child: _FloatingModelCallout(
            key: group.nodeKey,
            stats: stats,
            selected: isSelected,
            hovered: isHovered,
            serverFiltered: isFiltered,
            onTap: () => widget.onSelectGroup(group),
          ),
        ),
      ),
    ];
  }

  Widget _buildCompactGrid(int activePct) => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: ReviewHudColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: ReviewHudColors.borderStrong),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.view_in_ar_rounded,
                size: 16,
                color: ReviewHudColors.cyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '4D DIGITAL TWIN · 4 NHÓM NGƯỜI DÙNG',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: ReviewHudColors.text,
                  ),
                ),
              ),
              Text(
                '${widget.totalAccounts} TK · $activePct%',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10.5,
                  color: ReviewHudColors.cyan,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final pair in const [
          (AccountUserGroup.individual, AccountUserGroup.business),
          (AccountUserGroup.unclassified, AccountUserGroup.driver),
        ]) ...[
          Row(
            children: [
              Expanded(
                child: _FloatingModelCallout(
                  key: pair.$1.nodeKey,
                  stats: widget.statsByGroup[pair.$1]!,
                  selected: widget.selectedGroup == pair.$1,
                  hovered: _hoveredGroup == pair.$1,
                  serverFiltered: pair.$1.isServerFiltered(
                    activeRole: widget.activeRole,
                    activeCustomerType: widget.activeCustomerType,
                  ),
                  onTap: () => widget.onSelectGroup(pair.$1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FloatingModelCallout(
                  key: pair.$2.nodeKey,
                  stats: widget.statsByGroup[pair.$2]!,
                  selected: widget.selectedGroup == pair.$2,
                  hovered: _hoveredGroup == pair.$2,
                  serverFiltered: pair.$2.isServerFiltered(
                    activeRole: widget.activeRole,
                    activeCustomerType: widget.activeCustomerType,
                  ),
                  onTap: () => widget.onSelectGroup(pair.$2),
                ),
              ),
            ],
          ),
          if (pair.$1 == AccountUserGroup.individual) const SizedBox(height: 8),
        ],
      ],
    ),
  );
}

/// Thẻ chú thích kính tối nổi bên cạnh từng mô hình 3D (độ tương phản cao, không bị chói/chìm chữ).
class _FloatingModelCallout extends StatelessWidget {
  const _FloatingModelCallout({
    required this.stats,
    required this.selected,
    required this.hovered,
    required this.serverFiltered,
    required this.onTap,
    super.key,
  });

  final AccountGroupStats stats;
  final bool selected;
  final bool hovered;
  final bool serverFiltered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final group = stats.group;
    final color = group.color;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            // Giữ nền kính navy tối sâu kể cả khi chọn để chữ trắng & màu nhấn luôn sắc nét 100%
            color: selected
                ? const Color(0xF207162E)
                : hovered
                ? const Color(0xEB081A35)
                : const Color(0xD9051022),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? color
                  : (hovered || serverFiltered)
                  ? color.withValues(alpha: 0.72)
                  : ReviewHudColors.border,
              width: selected ? 1.5 : 1.0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.8),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      group.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(group.icon, size: 14, color: color),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${stats.total}',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'TK',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  if (stats.disabledCount > 0)
                    Text(
                      '${stats.disabledCount} khóa',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.red,
                      ),
                    )
                  else
                    Text(
                      '${stats.activeCount} hoạt động',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: ReviewHudColors.emerald,
                      ),
                    ),
                ],
              ),
              if (stats.activeOrdersCount > 0) ...[
                const SizedBox(height: 3),
                Text(
                  AccountStrings.activeOrders(stats.activeOrdersCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9.5,
                    color: ReviewHudColors.amber,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
