part of 'dashboard_hero.dart';

class _DeliveryStatus extends StatelessWidget {
  const _DeliveryStatus({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (order.status) {
      'pending' || 'confirmed' => (Icons.schedule_rounded, AppColors.warning),
      'assigned' ||
      'picking_up' => (Icons.inventory_2_outlined, AppColors.info),
      'delivering' => (Icons.local_shipping_outlined, AppColors.markerDriver),
      _ => (Icons.info_outline_rounded, AppColors.textSecondary),
    };

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: AppRadius.md,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: AppColors.primary, size: 16),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    _statusTitle(order.status),
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          _orderCode(order),
          style: AppTextStyles.mono.copyWith(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _RouteSummary extends StatelessWidget {
  const _RouteSummary({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RouteStop(
          icon: Icons.radio_button_checked_rounded,
          color: AppColors.markerPickup,
          label: DashboardStrings.pickupPrompt,
          address: order.pickupAddress,
        ),
        const SizedBox(height: AppSpacing.xs),
        _RouteStop(
          icon: Icons.location_on_rounded,
          color: AppColors.markerDrop,
          label: DashboardStrings.deliveryPrompt,
          address: order.deliveryAddress,
        ),
      ],
    );
  }
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.icon,
    required this.color,
    required this.label,
    required this.address,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String address;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            address,
            semanticsLabel: '$label. $address',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DriverSummary extends StatelessWidget {
  const _DriverSummary({required this.driver, required this.loading});

  final DriverModel? driver;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final name = driver?.fullName?.trim();
    final vehicle = driver?.vehicleSummary.trim();
    final plate = driver?.licensePlate?.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.person_outline_rounded,
          color: AppColors.textSecondary,
          size: 18,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            [
              if (name?.isNotEmpty == true)
                name!
              else if (loading)
                DashboardStrings.loadingDriver
              else
                DashboardStrings.driverDetailsUnavailable,
              if (vehicle?.isNotEmpty == true) vehicle!,
              if (plate?.isNotEmpty == true) plate!,
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
        if (driver?.rating case final double rating) ...[
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.star_rounded, color: AppColors.warning, size: 16),
          const SizedBox(width: AppSpacing.xs),
          Text(
            rating.toStringAsFixed(1),
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}
