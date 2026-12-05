import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show formatVnd;

import '../../support/constants/support_ticket_strings.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';

Color orderStatusHudColor(String status) => switch (status) {
  'delivered' => ReviewHudColors.emerald,
  'cancelled' => ReviewHudColors.red,
  'delivering' || 'picking_up' => ReviewHudColors.cyan,
  'assigned' || 'confirmed' => ReviewHudColors.blue,
  _ => ReviewHudColors.amber,
};

/// Thanh tiêu đề Command Center HUD cho tab Tra cứu đơn.
class SupportOrdersTopHeader extends StatelessWidget {
  const SupportOrdersTopHeader({
    required this.totalCount,
    required this.activeCount,
    required this.completedCount,
    required this.attentionCount,
    required this.onRefresh,
    required this.onSelectScope,
    super.key,
  });

  final int totalCount;
  final int activeCount;
  final int completedCount;
  final int attentionCount;
  final VoidCallback? onRefresh;
  final ValueChanged<SupportOrderScope> onSelectScope;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 1180;
        final refreshBtn = Material(
          color: ReviewHudColors.surface,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            onTap: onRefresh,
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
                    'Làm mới',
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
          clipper: const _OrderBannerClipper(),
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
                  'TRUNG TÂM TRA CỨU ĐƠN HÀNG',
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
                  'ORDER LOOKUP · VẬN ĐƠN, CHỨNG TỪ & LỊCH SỬ',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w600,
                    color: ReviewHudColors.cyan,
                  ),
                ),
              ],
            ),
          ),
        );

        final kpis = Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _OrderKpiChip(
              label: 'Tổng đơn',
              value: totalCount,
              tone: ReviewHudColors.cyan,
              onTap: () => onSelectScope(SupportOrderScope.all),
            ),
            _OrderKpiChip(
              label: 'Đang giao',
              value: activeCount,
              tone: ReviewHudColors.amber,
              onTap: () => onSelectScope(SupportOrderScope.active),
            ),
            _OrderKpiChip(
              label: 'Hoàn tất',
              value: completedCount,
              tone: ReviewHudColors.emerald,
              onTap: () => onSelectScope(SupportOrderScope.completed),
            ),
            _OrderKpiChip(
              label: 'Cần chú ý',
              value: attentionCount,
              tone: ReviewHudColors.red,
              onTap: () => onSelectScope(SupportOrderScope.attention),
            ),
          ],
        );

        if (compact) {
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [refreshBtn, banner, kpis],
          );
        }

        return Row(
          children: [
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: refreshBtn),
            ),
            const SizedBox(width: 8),
            Flexible(flex: 0, child: banner),
            const SizedBox(width: 8),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: kpis),
            ),
          ],
        );
      },
    ),
  );
}

/// Thanh tìm kiếm và lọc trạng thái cột danh sách đơn hàng (Dark HUD).
class SupportOrdersHudToolbar extends StatelessWidget {
  const SupportOrdersHudToolbar({
    required this.searchController,
    required this.scope,
    required this.scopeCounts,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onScopeChanged,
    required this.onRefresh,
    super.key,
  });

  final TextEditingController searchController;
  final SupportOrderScope scope;
  final Map<SupportOrderScope, int> scopeCounts;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<SupportOrderScope> onScopeChanged;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: ReviewHudColors.cyan,
                boxShadow: [
                  BoxShadow(color: ReviewHudColors.cyan, blurRadius: 8),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                SupportTicketStrings.ordersQueue,
                style: AppTextStyles.labelLarge.copyWith(
                  color: ReviewHudColors.text,
                  letterSpacing: 0.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: onRefresh,
              tooltip: 'Làm mới',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 19,
                color: ReviewHudColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('support-order-search'),
          controller: searchController,
          onChanged: onSearchChanged,
          textCapitalization: TextCapitalization.characters,
          style: AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.text),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Tìm mã đơn (VD: GH-10482)...',
            hintStyle: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: ReviewHudColors.cyan,
            ),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa mã đơn',
                    onPressed: onClearSearch,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
            filled: true,
            fillColor: ReviewHudColors.surfaceSubtle,
            focusColor: ReviewHudColors.surfaceSubtle,
            hoverColor: const Color(0xFF0A1D3D),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: ReviewHudColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: ReviewHudColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: ReviewHudColors.cyan),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (final item in SupportOrderScope.values)
              _ScopeChip(
                key: Key('support-order-scope-${item.name}'),
                label: '${item.label} · ${scopeCounts[item] ?? 0}',
                selected: scope == item,
                tone: switch (item) {
                  SupportOrderScope.active => ReviewHudColors.amber,
                  SupportOrderScope.completed => ReviewHudColors.emerald,
                  SupportOrderScope.attention => ReviewHudColors.red,
                  SupportOrderScope.all => ReviewHudColors.cyan,
                },
                onTap: () => onScopeChanged(item),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Thẻ vận đơn trong danh sách tra cứu Dark HUD.
class SupportOrderHudRow extends StatelessWidget {
  const SupportOrderHudRow({
    required this.order,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final SupportOrder order;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = orderStatusHudColor(order.status);
    final info = order.information;
    final cod = info.codCollectionAmount ?? 0;
    final total = info.totalPrice ?? order.totalPrice;
    final driverName = info.driver?.name?.trim();
    final recipientName = order.recipientName?.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: selected
            ? const Color(0x2800E5FF)
            : ReviewHudColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected
                    ? ReviewHudColors.cyan
                    : ReviewHudColors.borderSubtle,
                width: selected ? 1.3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      order.trackingCode,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.cyan,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: tone.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        SupportOrderUi.statusLabel(order.status),
                        style: AppTextStyles.labelSmall.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                          color: tone,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (total > 0)
                      Text(
                        formatVnd(total.round()),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: ReviewHudColors.text,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Icon(
                        Icons.trip_origin_rounded,
                        size: 11,
                        color: ReviewHudColors.emerald,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order.pickupAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 12,
                        color: ReviewHudColors.red,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        order.deliveryAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.text,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (recipientName != null && recipientName.isNotEmpty)
                      _MetaTag(
                        icon: Icons.person_outline_rounded,
                        label: recipientName,
                      ),
                    _MetaTag(
                      icon: Icons.two_wheeler_rounded,
                      label: driverName != null && driverName.isNotEmpty
                          ? driverName
                          : 'Chưa có tài xế',
                    ),
                    if (cod > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: ReviewHudColors.amber.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                            color: ReviewHudColors.amber.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Text(
                          'COD ${formatVnd(cod)}',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: ReviewHudColors.amber,
                          ),
                        ),
                      ),
                    Text(
                      SupportOrderUi.formatDateTime(order.updatedAt),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                        color: ReviewHudColors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Màn trống bên phải khi chưa chọn đơn trên desktop.
class SupportOrderHudEmptyDetail extends StatelessWidget {
  const SupportOrderHudEmptyDetail({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0x1F00E5FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ReviewHudColors.borderStrong),
                  boxShadow: const [
                    BoxShadow(color: Color(0x3300E5FF), blurRadius: 18),
                  ],
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 28,
                  color: ReviewHudColors.cyan,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'CHỌN MỘT ĐƠN HÀNG ĐỂ ĐỐI SOÁT',
              textAlign: TextAlign.center,
              style: AppTextStyles.headingSmall.copyWith(
                color: ReviewHudColors.text,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Nhập mã vận đơn ở cột trái hoặc bấm vào bất kỳ đơn hàng nào để xem lộ trình, liên hệ khách/tài xế, khoản thu COD, ảnh bằng chứng và lịch sử trạng thái.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: ReviewHudColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12.5, color: ReviewHudColors.textMuted),
      const SizedBox(width: 4),
      Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          fontSize: 11,
          color: ReviewHudColors.textSecondary,
        ),
      ),
    ],
  );
}

class _OrderKpiChip extends StatelessWidget {
  const _OrderKpiChip({
    required this.label,
    required this.value,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final int value;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: tone.withValues(alpha: value > 0 ? 0.14 : 0.06),
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: tone.withValues(alpha: value > 0 ? 0.55 : 0.22),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$value',
              style: AppTextStyles.mono.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tone,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: ReviewHudColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.tone,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? tone.withValues(alpha: 0.2)
        : ReviewHudColors.surfaceSubtle,
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected ? tone : ReviewHudColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            letterSpacing: 0,
            color: selected ? tone : ReviewHudColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}

class _OrderBannerClipper extends CustomClipper<Path> {
  const _OrderBannerClipper();

  @override
  Path getClip(Size size) {
    const cut = 16.0;
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width - cut, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(cut, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
  }

  @override
  bool shouldReclip(covariant _OrderBannerClipper oldClipper) => false;
}
