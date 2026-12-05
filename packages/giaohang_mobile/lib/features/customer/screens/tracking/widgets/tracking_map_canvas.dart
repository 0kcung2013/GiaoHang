part of '../tracking_screen.dart';

void _openTrackingFullscreen(
  BuildContext context,
  OrderModel order,
  String trackingCode,
) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) =>
          _TrackingFullscreenMap(order: order, trackingCode: trackingCode),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
      transitionDuration: reduceMotion ? Duration.zero : AppDuration.normal,
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : AppDuration.normal,
    ),
  );
}

class _TrackingFullscreenMap extends ConsumerWidget {
  const _TrackingFullscreenMap({
    required this.order,
    required this.trackingCode,
  });

  final OrderModel order;
  final String trackingCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracked = ref
        .watch(orderByTrackingCodeProvider(trackingCode))
        .valueOrNull;
    return Theme(
      data: _trackingTheme(context),
      child: _TrackingMap(
        order: tracked?.id == order.id ? tracked! : order,
        trackingCode: trackingCode,
        isFullscreen: true,
      ),
    );
  }
}

class TrackingMapCanvas extends StatelessWidget {
  const TrackingMapCanvas({
    super.key,
    required this.mapController,
    required this.initialCenter,
    required this.fullRoute,
    required this.trafficSegments,
    required this.pickupPoint,
    required this.deliveryPoint,
    this.isReturn = false,
    this.returnDestination,
    required LatLng? driverPosition,
    this.driverPositionListenable,
    required this.driverBearing,
    required this.completed,
    required this.isFullscreen,
    required this.phaseLegend,
    this.routeLabel,
    required this.onOpenFullscreen,
    required this.onCloseFullscreen,
  }) : _driverPosition = driverPosition;

  final MapController mapController;
  final LatLng initialCenter;
  final List<LatLng>? fullRoute;
  final List<DeliveryTrafficSegment> trafficSegments;
  final LatLng pickupPoint;
  final LatLng deliveryPoint;
  final bool isReturn;
  final LatLng? returnDestination;
  final LatLng? _driverPosition;
  final ValueListenable<LatLng?>? driverPositionListenable;
  LatLng? get driverPosition =>
      driverPositionListenable?.value ?? _driverPosition;
  final double? driverBearing;
  final bool completed;
  final bool isFullscreen;
  final String phaseLegend;
  final String? routeLabel;
  final VoidCallback onOpenFullscreen;
  final VoidCallback onCloseFullscreen;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(initialCenter: initialCenter, initialZoom: 15),
          children: [
            const CustomerMapTiles(),
            if (isReturn && driverPositionListenable != null)
              ValueListenableBuilder<LatLng?>(
                valueListenable: driverPositionListenable!,
                builder: (_, _, _) => _baseRouteLayer(),
              )
            else
              _baseRouteLayer(),
            if (trafficSegments.isNotEmpty)
              DeliveryTrafficRouteLayer(
                segments: trafficSegments,
                strokeWidth: 5,
              ),
            if (driverPositionListenable == null)
              _markers()
            else
              ValueListenableBuilder<LatLng?>(
                valueListenable: driverPositionListenable!,
                builder: (_, _, _) => _markers(),
              ),
          ],
        ),
        if (isFullscreen || trafficSegments.isNotEmpty)
          PositionedDirectional(
            start: AppSpacing.sm,
            end: AppSpacing.sm,
            top: AppSpacing.sm,
            child: SafeArea(
              top: isFullscreen,
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isFullscreen)
                    _TrackingMapActionButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Theo dõi đơn',
                      onTap: onCloseFullscreen,
                    ),
                  if (trafficSegments.isNotEmpty) ...[
                    if (isFullscreen) const SizedBox(height: AppSpacing.sm),
                    DeliveryTrafficMapLegend(segments: trafficSegments),
                  ],
                ],
              ),
            ),
          ),
        PositionedDirectional(
          start: AppSpacing.sm,
          end: AppSpacing.sm,
          bottom: AppSpacing.sm,
          child: SafeArea(
            top: false,
            bottom: isFullscreen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: _TrackingMapCaption(label: phaseLegend)),
                    if (!isFullscreen) ...[
                      const SizedBox(width: AppSpacing.sm),
                      _TrackingMapActionButton(
                        icon: Icons.fullscreen_rounded,
                        label: 'Xem bản đồ',
                        onTap: onOpenFullscreen,
                      ),
                    ],
                  ],
                ),
                if ((isFullscreen || (isReturn && returnDestination == null)) &&
                    routeLabel != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _TrackingMapCaption(label: routeLabel!),
                ],
                const SizedBox(height: AppSpacing.xs),
                const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _TrackingMapCaption(
                    label: '© OpenStreetMap contributors',
                    isAttribution: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _baseRouteLayer() {
    final route = fullRoute;
    if (route == null || route.length < 2) return const SizedBox.shrink();
    final current = driverPosition;
    // Return routes have no traffic segments: clip the blue line itself,
    // using the same animated position as the vehicle marker.
    final points = isReturn && current != null
        ? DeliveryMapUtils.remainingRoute(fullRoute: route, current: current)
        : route;
    if (isReturn && DeliveryMapUtils.remainingMeters(points) <= 0) {
      return const SizedBox.shrink();
    }
    return PolylineLayer(
      polylines: [
        Polyline(
          points: points,
          color: isReturn
              ? AppColors.routeLine
              : AppColors.routeLine.withValues(alpha: 0.2),
          strokeWidth: isReturn ? 5 : 4,
        ),
      ],
    );
  }

  Widget _markers() {
    final position = driverPosition;
    final route = fullRoute;
    final bearing = position == null || route == null
        ? driverBearing
        : TrackingLocationMotion.projectOntoRoute(
            position,
            route,
          )?.bearingDegrees;
    return MarkerLayer(
      markers: [
        if (!isReturn) ...[
          DeliveryMapMarkers.pickup(pickupPoint),
          DeliveryMapMarkers.dropoff(deliveryPoint),
        ] else if (returnDestination case final destination?)
          Marker(
            point: destination,
            width: DeliveryStopMarker.width,
            height: DeliveryStopMarker.height,
            child: const DeliveryStopMarker(
              color: AppColors.markerDrop,
              badge: 'H',
              label: 'Điểm hoàn hàng',
            ),
          ),
        if (position != null)
          DeliveryMapMarkers.driver(position, bearingDegrees: bearing),
      ],
    );
  }
}

extension on _TrackingMapState {
  void _fitCamera(LatLng? driver) {
    if (_hasInitialCameraFit) return;
    final points = _routeWaypoints(driver, _returnMission);
    if (points.isEmpty) return;
    try {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: widget.isFullscreen
              ? const EdgeInsets.fromLTRB(40, 112, 40, 96)
              : const EdgeInsets.fromLTRB(40, 48, 40, 48),
          maxZoom: 16,
        ),
      );
      _hasInitialCameraFit = true;
    } catch (_) {
      try {
        _mapController.move(points.first, 15);
        _hasInitialCameraFit = true;
      } catch (_) {}
    }
  }
}

class _TrackingMapActionButton extends StatelessWidget {
  const _TrackingMapActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, size: 24),
      style: IconButton.styleFrom(
        backgroundColor: SoftMinimalismColors.surface,
        foregroundColor: SoftMinimalismColors.ink,
        minimumSize: const Size.square(48),
        side: const BorderSide(color: SoftMinimalismColors.outline),
      ),
    );
  }
}

class _TrackingMapCaption extends StatelessWidget {
  const _TrackingMapCaption({required this.label, this.isAttribution = false});

  final String label;
  final bool isAttribution;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SoftMinimalismColors.surface,
        borderRadius: isAttribution ? AppRadius.full : AppRadius.lg,
        boxShadow: AppShadow.subtle,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isAttribution ? AppSpacing.sm : AppSpacing.md,
          vertical: isAttribution ? AppSpacing.xs : AppSpacing.sm,
        ),
        child: Text(
          label,
          maxLines: isAttribution ? null : 2,
          overflow: isAttribution ? null : TextOverflow.ellipsis,
          style: AppTextStyles.labelSmall.copyWith(
            color: isAttribution
                ? SoftMinimalismColors.muted
                : SoftMinimalismColors.ink,
          ),
        ),
      ),
    );
  }
}
