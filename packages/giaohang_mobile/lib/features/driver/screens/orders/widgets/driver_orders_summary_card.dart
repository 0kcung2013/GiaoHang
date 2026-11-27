import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import '../../../../../core/widgets/order_cargo_info_block.dart';
import '../../home/utils/driver_home_formatters.dart';
import '../../home/widgets/driver_order_finance_panel.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_orders_strings.dart';
import 'driver_orders_route.dart';

/// Chỉ trình bày dữ liệu và callback, không nhận/chuyển/hủy đơn ở đây.
class DriverOrdersSummaryCard extends StatelessWidget {
  const DriverOrdersSummaryCard({
    super.key,
    required this.order,
    required this.onOpen,
    required this.footer,
    this.completed = false,
    this.distance,
  });
  final OrderModel order;
  final VoidCallback onOpen;
  final Widget footer;
  final bool completed;
  final Widget? distance;

  @override
  Widget build(BuildContext context) => Material(
    color: DriverColors.bgCard,
    borderRadius: DriverStitchStyle.cardRadius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  displayOrderCode(order),
                  style: DriverStitchStyle.value.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: completed
                        ? DriverStitchStyle.success.withValues(alpha: .1)
                        : DriverStitchStyle.tint,
                    borderRadius: DriverRadius.full,
                  ),
                  child: Text(
                    completed
                        ? DriverOrdersStrings.completedLabel
                        : statusLabel(order.status),
                    style: DriverStitchStyle.caption.copyWith(
                      color: completed
                          ? DriverStitchStyle.success
                          : DriverStitchStyle.accentInk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              serviceTypeLabel(order.serviceType),
              style: DriverStitchStyle.small,
            ),
            if (!completed) ...[
              const SizedBox(height: 4),
              Text(
                '${DriverOrdersStrings.orderPriceLabel}: ${priceText(order)} · ${createdTimeText(order)}',
                style: DriverStitchStyle.small,
              ),
            ],
            const SizedBox(height: 20),
            DriverOrdersRoute(order: order),
            if (distance != null) ...[const SizedBox(height: 12), distance!],
            if (!completed && hasCargoInfo(order)) ...[
              const SizedBox(height: 16),
              OrderCargoInfoBlock(order: order, compact: true),
            ],
            const SizedBox(height: 16),
            if (!completed &&
                (order.requiresPaidGoodsDeposit ||
                    ![
                      'assigned',
                      'picking_up',
                      'delivering',
                    ].contains(order.status)))
              DriverOrderFinancePanel(order: order)
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: DriverStitchStyle.tintLow,
                  borderRadius: DriverRadius.xl,
                ),
                child: completed
                    ? _Amount(
                        label: DriverOrdersStrings.driverIncomeLabel,
                        value: order.netDriverIncome,
                        prominent: true,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _Amount(
                                  label: order.status == 'delivering'
                                      ? DriverOrdersStrings
                                            .receiverCollectionLabel
                                      : DriverOrdersStrings.advanceLabel,
                                  value: order.status == 'delivering'
                                      ? order.receiverCollectionAmount
                                      : order.driverAdvanceAmount,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _Amount(
                                  label: DriverOrdersStrings.netIncomeLabel,
                                  value: order.driverNetEarning,
                                  prominent: true,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            order.status == 'delivering'
                                ? '${DriverOrdersStrings.advanceLabel}: ${formatVnd(order.driverAdvanceAmount)}'
                                : '${DriverOrdersStrings.receiverCollectionLabel}: ${formatVnd(order.receiverCollectionAmount)}',
                            style: DriverStitchStyle.small,
                          ),
                        ],
                      ),
              ),
            if ((order.note ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: DriverStitchStyle.tintLow,
                  borderRadius: DriverRadius.xl,
                ),
                child: Text(order.note!.trim(), style: DriverStitchStyle.body),
              ),
            ],
            const SizedBox(height: 16),
            footer,
          ],
        ),
      ),
    ),
  );
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.value,
    this.prominent = false,
  });
  final String label;
  final num value;
  final bool prominent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: DriverStitchStyle.caption),
      const SizedBox(height: 4),
      Text(
        formatVnd(value),
        style: DriverStitchStyle.heading.copyWith(
          color: prominent
              ? DriverStitchStyle.accentInk
              : DriverStitchStyle.foreground,
        ),
      ),
    ],
  );
}
