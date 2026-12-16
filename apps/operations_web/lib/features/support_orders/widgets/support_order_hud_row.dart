import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show formatVnd;

import '../../support/widgets/support_work_theme.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';
import 'support_order_lookup_style.dart';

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
    final info = order.information;
    final cod = info.codCollectionAmount ?? 0;
    final total = info.totalPrice ?? order.totalPrice;
    final driver = info.driver?.name?.trim();
    final recipient = order.recipientName?.trim();

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? OrderLookupStyle.blueSoft : SupportWorkColors.panel,
        child: InkWell(
          onTap: onTap,
          hoverColor: OrderLookupStyle.blue.withValues(alpha: .045),
          focusColor: OrderLookupStyle.blue.withValues(alpha: .13),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  width: 4,
                  color: selected ? OrderLookupStyle.blue : Colors.transparent,
                ),
                bottom: const BorderSide(color: SupportWorkColors.border),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 13, 16, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 9,
                        runSpacing: 4,
                        children: [
                          Text(
                            order.trackingCode,
                            style: OrderLookupStyle.number(
                              size: 15,
                              color: selected
                                  ? OrderLookupStyle.blue
                                  : OrderLookupStyle.navy,
                            ),
                          ),
                          OrderStatusLabel(order.status),
                        ],
                      ),
                    ),
                    if (total > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        formatVnd(total.round()),
                        style: OrderLookupStyle.number(),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 9),
                _RoutePreview(order: order),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 10,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (recipient != null && recipient.isNotEmpty)
                      _MetaTag(
                        icon: Icons.person_outline_rounded,
                        label: recipient,
                      ),
                    _MetaTag(
                      icon: Icons.two_wheeler_rounded,
                      label: driver != null && driver.isNotEmpty
                          ? driver
                          : 'Chưa có tài xế',
                    ),
                    if (cod > 0)
                      Text(
                        'COD ${formatVnd(cod)}',
                        style: OrderLookupStyle.number(
                          size: 11.5,
                          color: OrderLookupStyle.amber,
                        ),
                      ),
                    Text(
                      SupportOrderUi.formatDateTime(order.updatedAt),
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        color: SupportWorkColors.textSecondary,
                      ).copyWith(fontFeatures: SupportWorkText.tabular),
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

class _RoutePreview extends StatelessWidget {
  const _RoutePreview({required this.order});
  final SupportOrder order;

  @override
  Widget build(BuildContext context) {
    Widget address(String text, {required bool pickup}) => Tooltip(
      message: text,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SupportWorkText.sans(
          fontSize: 12.5,
          height: 1.45,
          fontWeight: pickup ? FontWeight.w400 : FontWeight.w500,
          color: pickup
              ? SupportWorkColors.textSecondary
              : SupportWorkColors.text,
        ),
      ),
    );
    return Row(
      children: [
        Column(
          children: [
            const Icon(
              Icons.trip_origin_rounded,
              size: 12,
              color: OrderLookupStyle.green,
            ),
            Container(
              width: 1.5,
              height: MediaQuery.textScalerOf(context).scale(10),
              color: SupportWorkColors.borderStrong,
            ),
            const Icon(
              Icons.location_on_rounded,
              size: 14,
              color: OrderLookupStyle.red,
            ),
          ],
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              address(order.pickupAddress, pickup: true),
              const SizedBox(height: 4),
              address(order.deliveryAddress, pickup: false),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: SupportWorkColors.textMuted),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            color: SupportWorkColors.textSecondary,
          ),
        ),
      ),
    ],
  );
}
