import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../reviews/widgets/driver_rate_customer_sheet.dart';
import '../../home/utils/driver_home_formatters.dart';
import '../../widgets/driver_stitch_style.dart';
import '../dialogs/driver_completed_order_detail_sheet.dart';
import '../utils/driver_orders_strings.dart';
import 'driver_orders_summary_card.dart';

class DriverCompletedOrderCard extends ConsumerWidget {
  const DriverCompletedOrderCard({super.key, required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open() => showDriverCompletedOrderDetailSheet(
      context: context,
      order: order,
      onRateCustomer: () =>
          showDriverRateCustomerSheet(context: context, order: order),
    );
    return Semantics(
      button: true,
      label:
          '${DriverOrdersStrings.detailTitle} ${displayOrderCode(order)}, ${DriverOrdersStrings.completedLabel}',
      child: DriverOrdersSummaryCard(
        key: ValueKey('driver-completed-order-${order.id}'),
        order: order,
        completed: true,
        onOpen: open,
        footer: Row(
          children: [
            const Icon(
              Icons.access_time_rounded,
              size: 18,
              color: DriverStitchStyle.secondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${DriverOrdersStrings.completedLabel} lúc ${deliveredTimeText(order)}',
                style: DriverStitchStyle.small,
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: DriverStitchStyle.accentInk,
            ),
          ],
        ),
      ),
    );
  }
}
