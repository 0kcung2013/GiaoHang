part of '../tracking_screen.dart';

class _TrackedOrderHero extends StatelessWidget {
  const _TrackedOrderHero({
    required this.order,
    required this.trackingCode,
    required this.isRefreshing,
    required this.onRefresh,
    this.onRecreate,
  });

  final OrderModel order;
  final String trackingCode;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback? onRecreate;

  @override
  Widget build(BuildContext context) {
    final status = order.effectiveStatusAt(DateTime.now());
    final showMap = _shouldShowOrderMap(order);
    final deliveredAt = order.actualDeliveredAt;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final minimumMapHeight = 210.0 + 88 * (scale - 1).clamp(0.0, 1.5);
    return _TrackingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TrackedOrderHeading(
            order: order,
            status: status,
            isRefreshing: isRefreshing,
            onRefresh: onRefresh,
          ),
          const SizedBox(height: AppSpacing.md),
          if (status == 'cancelled')
            Text(
              OrderEtaStrings.ended,
              style: AppTextStyles.bodySmall.copyWith(
                color: SoftMinimalismColors.muted,
              ),
            )
          else if (status == 'delivered' && deliveredAt != null)
            Text(
              'Đã giao lúc ${_formatOrderDateTime(deliveredAt)}',
              style: AppTextStyles.bodySmall.copyWith(
                color: SoftMinimalismColors.muted,
              ),
            )
          else if (TrackingMapPhase.fromStatus(status).isReturn)
            Text(_statusDescription(status), style: AppTextStyles.bodySmall)
          else
            OrderEtaPanel(order: order),
          const SizedBox(height: AppSpacing.md),
          if (showMap)
            LayoutBuilder(
              builder: (context, constraints) => _TrackingMap(
                order: order,
                trackingCode: trackingCode,
                height: (constraints.maxWidth / 1.35)
                    .clamp(minimumMapHeight, 380.0)
                    .toDouble(),
              ),
            )
          else
            _TrackingRouteSummary(order: order),
          if (onRecreate != null && status == 'cancelled') ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              key: const Key('tracking-recreate-order-button'),
              onPressed: onRecreate,
              icon: const Icon(Icons.replay_rounded, size: 20),
              label: const Text('Tạo lại đơn này'),
              style: FilledButton.styleFrom(
                backgroundColor: SoftMinimalismColors.accent,
                foregroundColor: SoftMinimalismColors.ink,
                minimumSize: const Size.fromHeight(48),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.full,
                ),
                textStyle: AppTextStyles.labelLarge,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrackedOrderHeading extends StatelessWidget {
  const _TrackedOrderHeading({
    required this.order,
    required this.status,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final OrderModel order;
  final String status;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'cancelled' => AppColors.error,
      'delivered' || 'delivering' || 'returned' => AppColors.success,
      'pending' ||
      'confirmed' ||
      'assignment_timeout' => SoftMinimalismColors.accentInk,
      _ => AppColors.info,
    };
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mã vận đơn',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: SoftMinimalismColors.muted,
                    ),
                  ),
                  Text(
                    _trackingCodeLabel(order),
                    style: AppTextStyles.headingSmall.copyWith(
                      color: SoftMinimalismColors.ink,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: AppRadius.full,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: AppSpacing.sm, color: color),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          _statusLabel(status),
                          style: AppTextStyles.labelMedium.copyWith(
                            color: SoftMinimalismColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton(
          tooltip: 'Làm mới trạng thái đơn hàng',
          onPressed: isRefreshing ? null : onRefresh,
          style: IconButton.styleFrom(
            backgroundColor: SoftMinimalismColors.tint,
            foregroundColor: SoftMinimalismColors.ink,
            minimumSize: const Size.square(48),
          ),
          icon: isRefreshing
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: SoftMinimalismColors.accentInk,
                  ),
                )
              : const Icon(Icons.refresh_rounded, size: 22),
        ),
      ],
    );
  }
}

class _TrackingRouteSummary extends StatelessWidget {
  const _TrackingRouteSummary({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TrackingRouteStop(
          label: 'Điểm lấy hàng',
          address: order.pickupAddress,
          color: AppColors.markerPickup,
        ),
        const Padding(
          padding: EdgeInsets.only(
            left: 11,
            top: AppSpacing.xs,
            bottom: AppSpacing.xs,
          ),
          child: SizedBox(
            width: 2,
            height: AppSpacing.sm,
            child: ColoredBox(color: SoftMinimalismColors.outline),
          ),
        ),
        _TrackingRouteStop(
          label: 'Điểm giao hàng',
          address: order.deliveryAddress,
          color: AppColors.markerDrop,
        ),
      ],
    );
  }
}

class _TrackingRouteStop extends StatelessWidget {
  const _TrackingRouteStop({
    required this.label,
    required this.address,
    required this.color,
  });

  final String label;
  final String address;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSpacing.xl2,
          height: AppSpacing.xl2,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.circle, size: AppSpacing.sm, color: color),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: SoftMinimalismColors.muted,
                ),
              ),
              Text(
                address.isEmpty ? 'Chưa cập nhật' : address,
                style: AppTextStyles.labelLarge.copyWith(
                  color: SoftMinimalismColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
