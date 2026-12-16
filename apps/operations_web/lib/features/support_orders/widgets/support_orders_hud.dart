import 'package:flutter/material.dart';

import '../../support/constants/support_ticket_strings.dart';
import '../../support/widgets/support_work_theme.dart';
import '../models/support_order.dart';
import '../utils/support_order_information_strings.dart';
import 'support_order_lookup_style.dart';

const _assignedBlue = Color(0xFF2563EB);

Color orderStatusHudColor(String status) => switch (status) {
  'delivered' || 'returned' => SupportWorkColors.success,
  'cancelled' || 'risk_hold' => SupportWorkColors.error,
  'delivering' || 'picking_up' => SupportWorkColors.cyan,
  'assigned' || 'confirmed' => _assignedBlue,
  _ => SupportWorkColors.warning,
};

class SupportOrdersTopHeader extends StatelessWidget {
  const SupportOrdersTopHeader({
    required this.onRefresh,
    this.recovery,
    super.key,
  });

  final VoidCallback? onRefresh;
  final Widget? recovery;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 680;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: OrderLookupStyle.blue,
                    borderRadius: SupportWorkRadius.modalBorder,
                  ),
                  child: const Icon(
                    Icons.manage_search_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    SupportTicketStrings.ordersQueue,
                    style: SupportWorkText.sans(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.5,
                      color: OrderLookupStyle.navy,
                    ),
                  ),
                ),
                if (!compact && recovery != null) ...[
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: recovery!,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                IconButton.outlined(
                  onPressed: onRefresh,
                  tooltip: SupportOrderInformationStrings.refresh,
                  style: IconButton.styleFrom(
                    foregroundColor: OrderLookupStyle.navy,
                    backgroundColor: Colors.white,
                    side: const BorderSide(
                      color: SupportWorkColors.borderStrong,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            if (compact && recovery != null) ...[
              const SizedBox(height: 8),
              recovery!,
            ],
          ],
        );
      },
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
    super.key,
  });

  final TextEditingController searchController;
  final SupportOrderScope scope;
  final Map<SupportOrderScope, int> scopeCounts;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<SupportOrderScope> onScopeChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            labelText: SupportOrderInformationStrings.searchCode,
            hintText: SupportOrderInformationStrings.codeExample,
            floatingLabelStyle: SupportWorkText.sans(
              fontSize: 14,
              color: OrderLookupStyle.blue,
            ),
            hintStyle: SupportWorkText.sans(
              fontSize: 12.5,
              color: SupportWorkColors.textMuted,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 21,
              color: OrderLookupStyle.blue,
            ),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: SupportOrderInformationStrings.clearSearch,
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
              borderSide: BorderSide(color: OrderLookupStyle.blue, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoRows =
                constraints.maxWidth <
                328 * MediaQuery.textScalerOf(context).scale(1);
            return Wrap(
              children: [
                for (final item in SupportOrderScope.values)
                  SizedBox(
                    width: constraints.maxWidth / (twoRows ? 2 : 4),
                    child: _ScopeTab(
                      key: Key('support-order-scope-${item.name}'),
                      scope: item,
                      count: scopeCounts[item] ?? 0,
                      selected: scope == item,
                      onTap: () => onScopeChanged(item),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _ScopeTab extends StatelessWidget {
  const _ScopeTab({
    required this.scope,
    required this.count,
    required this.selected,
    required this.onTap,
    super.key,
  });
  final SupportOrderScope scope;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = switch (scope) {
      SupportOrderScope.all => OrderLookupStyle.blue,
      SupportOrderScope.active => OrderLookupStyle.amber,
      SupportOrderScope.completed => OrderLookupStyle.green,
      SupportOrderScope.attention => OrderLookupStyle.red,
    };
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tone.withValues(alpha: .07) : Colors.transparent,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 3,
                  color: selected ? tone : Colors.transparent,
                ),
              ),
            ),
            child: Column(
              children: [
                Text(
                  '$count',
                  style: OrderLookupStyle.number(size: 17, color: tone),
                ),
                Text(
                  scope.label,
                  textAlign: TextAlign.center,
                  style: SupportWorkText.sans(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? tone : SupportWorkColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
