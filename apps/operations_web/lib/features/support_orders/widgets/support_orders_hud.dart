import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show formatVnd;

import '../../support/constants/support_ticket_strings.dart';
import '../../support/widgets/support_work_theme.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';

const _assignedBlue = Color(0xFF2563EB);

Color orderStatusHudColor(String status) => switch (status) {
  'delivered' || 'returned' => SupportWorkColors.success,
  'cancelled' || 'risk_hold' => SupportWorkColors.error,
  'delivering' || 'picking_up' => SupportWorkColors.cyan,
  'assigned' || 'confirmed' => _assignedBlue,
  _ => SupportWorkColors.warning,
};

/// Thanh tiêu đề Light Operations cho tab Tra cứu đơn.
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
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 980;
          final refreshBtn = OutlinedButton.icon(
            onPressed: onRefresh,
            style: OutlinedButton.styleFrom(
              foregroundColor: SupportWorkColors.text,
              backgroundColor: SupportWorkColors.panel,
              side: const BorderSide(color: SupportWorkColors.borderStrong),
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              shape: const RoundedRectangleBorder(
                borderRadius: SupportWorkRadius.controlBorder,
              ),
            ),
            icon: const Icon(
              Icons.refresh_rounded,
              size: 15,
              color: SupportWorkColors.cyan,
            ),
            label: Text(
              'Làm mới',
              style: SupportWorkText.sans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.text,
              ),
            ),
          );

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
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: SupportWorkColors.cyan,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TRUNG TÂM TRA CỨU ĐƠN HÀNG',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: compact ? 13.5 : 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'ORDER LOOKUP · VẬN ĐƠN, CHỨNG TỪ & LỊCH SỬ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.mono(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final kpis = Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _OrderKpiChip(
                label: 'Tổng đơn',
                value: totalCount,
                tone: SupportWorkColors.cyan,
                onTap: () => onSelectScope(SupportOrderScope.all),
              ),
              _OrderKpiChip(
                label: 'Đang giao',
                value: activeCount,
                tone: SupportWorkColors.warning,
                onTap: () => onSelectScope(SupportOrderScope.active),
              ),
              _OrderKpiChip(
                label: 'Hoàn tất',
                value: completedCount,
                tone: SupportWorkColors.success,
                onTap: () => onSelectScope(SupportOrderScope.completed),
              ),
              _OrderKpiChip(
                label: 'Cần chú ý',
                value: attentionCount,
                tone: SupportWorkColors.error,
                onTap: () => onSelectScope(SupportOrderScope.attention),
              ),
              refreshBtn,
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titleBlock,
                const SizedBox(height: 10),
                kpis,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 12),
              kpis,
            ],
          );
        },
      ),
    ),
  );
}

/// Thanh tìm kiếm và lọc trạng thái cột danh sách đơn hàng.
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
            const Icon(
              Icons.receipt_long_outlined,
              size: 17,
              color: SupportWorkColors.cyan,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                SupportTicketStrings.ordersQueue,
                style: SupportWorkText.sans(
                  fontSize: 14.5,
                  color: SupportWorkColors.text,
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
                color: SupportWorkColors.textSecondary,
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
          style: SupportWorkText.sans(
            fontSize: 13,
            color: SupportWorkColors.text,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Tìm mã đơn (VD: GH-10482)...',
            hintStyle: SupportWorkText.sans(
              fontSize: 12.5,
              color: SupportWorkColors.textMuted,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: SupportWorkColors.cyan,
            ),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa mã đơn',
                    onPressed: onClearSearch,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
            filled: true,
            fillColor: SupportWorkColors.bgPage,
            focusColor: SupportWorkColors.bgPage,
            hoverColor: SupportWorkColors.panelElevated,
            border: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.borderStrong),
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.borderStrong),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.cyan, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in SupportOrderScope.values)
              _ScopeChip(
                key: Key('support-order-scope-${item.name}'),
                label: '${item.label} · ${scopeCounts[item] ?? 0}',
                selected: scope == item,
                tone: switch (item) {
                  SupportOrderScope.active => SupportWorkColors.warning,
                  SupportOrderScope.completed => SupportWorkColors.success,
                  SupportOrderScope.attention => SupportWorkColors.error,
                  SupportOrderScope.all => SupportWorkColors.cyan,
                },
                onTap: () => onScopeChanged(item),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Thẻ vận đơn trong danh sách tra cứu Light Operations.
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Material(
        color: selected
            ? SupportWorkColors.selectedRow
            : SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          hoverColor: SupportWorkColors.panelElevated,
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: selected
                    ? SupportWorkColors.cyan
                    : SupportWorkColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      order.trackingCode,
                      style: SupportWorkText.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.cyan,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: 0.11),
                        borderRadius: SupportWorkRadius.pillBorder,
                        border: Border.all(color: tone.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        SupportOrderUi.statusLabel(order.status),
                        style: SupportWorkText.sans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: tone,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (total > 0)
                      Text(
                        formatVnd(total.round()),
                        style: SupportWorkText.mono(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.trip_origin_rounded,
                        size: 11,
                        color: SupportWorkColors.success,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order.pickupAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          color: SupportWorkColors.textSecondary,
                          fontSize: 12,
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
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 12.5,
                        color: SupportWorkColors.error,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        order.deliveryAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          color: SupportWorkColors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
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
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: SupportWorkColors.warningSoft,
                          borderRadius: SupportWorkRadius.pillBorder,
                          border: Border.all(
                            color: SupportWorkColors.warningBorder,
                          ),
                        ),
                        child: Text(
                          'COD ${formatVnd(cod)}',
                          style: SupportWorkText.mono(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.warning,
                          ),
                        ),
                      ),
                    Text(
                      SupportOrderUi.formatDateTime(order.updatedAt),
                      style: SupportWorkText.mono(
                        fontSize: 10.5,
                        color: SupportWorkColors.textMuted,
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
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: SupportWorkColors.cyanSoft,
                  borderRadius: SupportWorkRadius.modalBorder,
                  border: Border.all(color: SupportWorkColors.cyanBorder),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 26,
                  color: SupportWorkColors.cyan,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'CHỌN MỘT ĐƠN HÀNG ĐỂ ĐỐI SOÁT',
              textAlign: TextAlign.center,
              style: SupportWorkText.sans(
                fontSize: 15,
                color: SupportWorkColors.text,
                letterSpacing: 0.3,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Nhập mã vận đơn ở cột trái hoặc bấm vào bất kỳ đơn hàng nào để xem lộ trình, liên hệ khách/tài xế, khoản thu COD, ảnh bằng chứng và lịch sử trạng thái.',
              textAlign: TextAlign.center,
              style: SupportWorkText.sans(
                fontSize: 13,
                color: SupportWorkColors.textSecondary,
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
      Icon(icon, size: 12.5, color: SupportWorkColors.textMuted),
      const SizedBox(width: 4),
      Text(
        label,
        style: SupportWorkText.sans(
          fontSize: 11.5,
          color: SupportWorkColors.textSecondary,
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
    color: value > 0
        ? tone.withValues(alpha: 0.08)
        : SupportWorkColors.bgPage,
    borderRadius: SupportWorkRadius.controlBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.controlBorder,
      hoverColor: tone.withValues(alpha: 0.14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(
            color: value > 0
                ? tone.withValues(alpha: 0.35)
                : SupportWorkColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$value',
              style: SupportWorkText.mono(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: value > 0 ? tone : SupportWorkColors.textMuted,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: SupportWorkText.sans(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.textSecondary,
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
        ? tone.withValues(alpha: 0.12)
        : SupportWorkColors.bgPage,
    borderRadius: SupportWorkRadius.pillBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.pillBorder,
      hoverColor: SupportWorkColors.panelElevated,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.pillBorder,
          border: Border.all(
            color: selected
                ? tone.withValues(alpha: 0.65)
                : SupportWorkColors.border,
          ),
        ),
        child: Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? tone : SupportWorkColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}
