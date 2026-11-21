import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../../../delivery_eta/widgets/order_eta_panel.dart';
import '../dashboard_strings.dart';

part 'dashboard_hero_components.dart';
part 'dashboard_hero_utils.dart';

class DashboardActiveDeliveryCard extends ConsumerWidget {
  const DashboardActiveDeliveryCard({super.key, required this.activeOrders});

  final List<OrderModel> activeOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (activeOrders.isEmpty) return const SizedBox.shrink();

    final order = ([...activeOrders]..sort(_compareActiveOrders)).first;
    final driverAsync = order.driverId == null
        ? null
        : ref.watch(assignedDriverProvider(order.id));

    return Column(
      children: [
        _ActiveDeliveriesHeader(count: activeOrders.length),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: AppRadius.xl,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DeliveryStatus(order: order),
              const SizedBox(height: AppSpacing.lg),
              _RouteSummary(order: order),
              if (driverAsync != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _DriverSummary(
                  driver: driverAsync.valueOrNull,
                  loading: driverAsync.isLoading,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              OrderEtaPanel(
                key: ValueKey(order.id),
                order: order,
                showDetails: false,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => _openTracking(context, order),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AppColors.primary,
                  backgroundColor: AppColors.accentLight,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.md,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.near_me_outlined, size: 18),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        DashboardStrings.trackDelivery,
                        style: AppTextStyles.labelMedium,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActiveDeliveriesHeader extends StatelessWidget {
  const _ActiveDeliveriesHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                DashboardStrings.activeDeliveries,
                style: AppTextStyles.headingSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (count > 1)
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: AppRadius.full,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(
                      '$count',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (count > 1) ...[
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: () => context.go('/customer-home?tab=orders'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(48, 48),
              textStyle: AppTextStyles.labelMedium,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            ),
            child: const Text(DashboardStrings.seeAllDeliveries),
          ),
        ],
      ],
    );
  }
}
