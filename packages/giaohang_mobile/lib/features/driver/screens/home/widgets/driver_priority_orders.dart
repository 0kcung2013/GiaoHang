import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/location/driver_workload_policy.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/driver_task_priority_provider.dart';
import '../../../recipient_hold/driver_held_order_card.dart';
import '../../../recipient_hold/driver_working_order_card.dart';
import '../driver_home_strings.dart';
import 'driver_order_card.dart';

class DriverPriorityOrders extends ConsumerWidget {
  const DriverPriorityOrders({super.key, required this.activeOrders});

  final List<OrderModel> activeOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (activeOrders.isEmpty) return const _EmptyPriorityState();

    final held = activeOrders
        .where((order) => order.isRecipientHeld)
        .firstOrNull;
    if (held != null ||
        (activeOrders.length > 1 &&
            activeOrders.any((order) => order.recipientHold != null))) {
      final priority = DriverWorkloadPolicy.locationOwner(
        activeOrders,
        preferredOrderId: ref.watch(driverPriorityOrderIdProvider),
      );
      final working =
          activeOrders.where(DriverWorkloadPolicy.isWorking).toList()..sort(
            (a, b) => (a.id == priority?.id ? 0 : 1).compareTo(
              b.id == priority?.id ? 0 : 1,
            ),
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          for (final order in working)
            DriverWorkingOrderCard(
              key: ValueKey(order.id),
              order: order,
              isPriority: order.id == priority?.id,
            ),
          if (held != null) DriverHeldOrderCard(order: held),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        for (final order in activeOrders.take(2))
          DriverOrderCard(
            key: ValueKey(order.id),
            order: order,
            showDashboardSummary: true,
          ),
      ],
    );
  }
}

class _EmptyPriorityState extends StatelessWidget {
  const _EmptyPriorityState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl2,
      ),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        border: Border.all(color: DriverColors.border),
      ),
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          const Icon(
            Icons.inbox_outlined,
            color: DriverColors.textSecondary,
            size: 24,
          ),
          Text(
            DriverHomeStrings.emptyActiveOrders,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelLarge,
          ),
        ],
      ),
    );
  }
}
