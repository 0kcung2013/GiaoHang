import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/services/free_pick_service.dart';
import '../free_pick_strings.dart';
import '../utils/free_pick_radius.dart';
import 'free_pick_radius_controls.dart';

class FreePickMapCanvas extends StatelessWidget {
  const FreePickMapCanvas({
    super.key,
    this.mapController,
    required this.driverPosition,
    required this.orders,
    required this.searchRadiusMeters,
    required this.selectedOrderId,
    required this.onMapSettled,
    required this.onOrderSelected,
    required this.onLocate,
    required this.onRadiusIncrease,
    required this.onRadiusDecrease,
    this.minimumRadiusMeters = freePickDefaultRadiusMeters,
    this.maximumRadiusMeters = freePickMaximumRadiusMeters,
    this.showSearchRadius = true,
    this.showBaseMap = true,
  });

  static const serviceRadiusMeters = freePickRadiusMeters;
  static const overviewZoom = 13.0;
  static const fallbackCenter = LatLng(10.7769, 106.7009);

  final MapController? mapController;
  final LatLng? driverPosition;
  final List<OrderModel> orders;
  final double searchRadiusMeters;
  final double minimumRadiusMeters, maximumRadiusMeters;
  final String? selectedOrderId;
  final ValueChanged<FreePickViewport> onMapSettled;
  final ValueChanged<OrderModel> onOrderSelected;
  final VoidCallback onLocate;
  final VoidCallback onRadiusIncrease;
  final VoidCallback onRadiusDecrease;
  final bool showSearchRadius;
  final bool showBaseMap;

  @override
  Widget build(BuildContext context) {
    final shouldShowRadius =
        showSearchRadius &&
        driverPosition != null &&
        searchRadiusMeters.isFinite &&
        searchRadiusMeters > 0;

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: driverPosition ?? fallbackCenter,
            initialZoom: overviewZoom,
            minZoom: 8,
            maxZoom: 19,
            onMapReady: () => _emitViewport(mapController),
            onMapEvent: (event) {
              if (event is MapEventMoveEnd ||
                  event is MapEventFlingAnimationEnd ||
                  event is MapEventDoubleTapZoomEnd) {
                _emitBounds(event.camera.visibleBounds);
              }
            },
          ),
          children: [
            if (showBaseMap)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.datn.giaohang',
                maxNativeZoom: 19,
              ),
            if (shouldShowRadius)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: driverPosition!,
                    radius: searchRadiusMeters,
                    useRadiusInMeter: true,
                    color: _radiusColor.withValues(alpha: 0.08),
                    borderColor: _radiusColor.withValues(alpha: 0.7),
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                if (driverPosition != null) _driverMarker(driverPosition!),
                ..._visibleOrders.map(_orderMarker),
              ],
            ),
            if (showBaseMap)
              SimpleAttributionWidget(
                source: Text(
                  'OpenStreetMap contributors',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 9,
                    color: DriverColors.textSecondary,
                  ),
                ),
                backgroundColor: DriverColors.bgCard.withValues(alpha: 0.86),
              ),
          ],
        ),
        Positioned(
          right: AppSpacing.md,
          top: AppSpacing.xl5 + AppSpacing.sm,
          child: Tooltip(
            message: FreePickStrings.currentLocation,
            child: Semantics(
              button: true,
              label: shouldShowRadius
                  ? '${FreePickStrings.currentLocation}. '
                        '${FreePickStrings.radiusSemantics(searchRadiusMeters)}'
                  : FreePickStrings.currentLocation,
              child: Material(
                color: DriverColors.info,
                shape: const CircleBorder(),
                elevation: 4,
                child: InkWell(
                  onTap: onLocate,
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(
                      Icons.my_location_rounded,
                      color: DriverColors.textOnAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (shouldShowRadius)
          Positioned(
            left: AppSpacing.md,
            top: AppSpacing.xl5 * 2,
            child: FreePickRadiusControls(
              minimumRadiusMeters: minimumRadiusMeters,
              maximumRadiusMeters: maximumRadiusMeters,
              radiusMeters: searchRadiusMeters,
              onIncrease: onRadiusIncrease,
              onDecrease: onRadiusDecrease,
            ),
          ),
        if (shouldShowRadius)
          Positioned(
            left: AppSpacing.md,
            bottom: AppSpacing.xl2 + 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: DriverColors.bgCard.withValues(alpha: 0.94),
                borderRadius: DriverRadius.full,
                border: Border.all(
                  color: DriverColors.info.withValues(alpha: 0.34),
                ),
                boxShadow: AppShadow.card,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: searchRadiusMeters > minimumRadiusMeters
                            ? DriverColors.accent
                            : DriverColors.info,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      FreePickStrings.radiusBadge(searchRadiusMeters),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: DriverColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Color get _radiusColor => searchRadiusMeters > minimumRadiusMeters
      ? DriverColors.accent
      : DriverColors.info;

  Marker _driverMarker(LatLng position) {
    return Marker(
      point: position,
      width: 46,
      height: 46,
      child: const _MapPin(
        icon: Icons.navigation_rounded,
        color: DriverColors.success,
        semanticLabel: 'Vị trí tài xế',
      ),
    );
  }

  Marker _orderMarker(OrderModel order) {
    final selected = order.id == selectedOrderId;
    return Marker(
      point: LatLng(order.pickupLat, order.pickupLng),
      width: selected ? 56 : 48,
      height: selected ? 56 : 48,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onOrderSelected(order),
        child: _OrderDot(
          key: ValueKey('free-pick-order-marker-${order.id}'),
          selected: selected,
          color: selected ? DriverColors.accent : DriverColors.markerPickup,
          semanticLabel: selected
              ? 'Đang xem đơn ${order.trackingCode}'
              : 'Chọn đơn ${order.trackingCode}',
        ),
      ),
    );
  }

  Iterable<OrderModel> get _visibleOrders => orders;

  void _emitViewport(MapController? controller) {
    if (controller == null) return;
    _emitBounds(controller.camera.visibleBounds);
  }

  void _emitBounds(LatLngBounds bounds) {
    onMapSettled(
      FreePickViewport(
        south: bounds.south,
        west: bounds.west,
        north: bounds.north,
        east: bounds.east,
      ),
    );
  }
}

class _OrderDot extends StatelessWidget {
  const _OrderDot({
    super.key,
    required this.selected,
    required this.color,
    required this.semanticLabel,
  });

  final bool selected;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Center(
        child: AnimatedContainer(
          duration: AppDuration.fast,
          width: selected ? 38 : 26,
          height: selected ? 38 : 26,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: DriverColors.bgCard,
              width: selected ? 4 : 3,
            ),
            boxShadow: selected ? AppShadow.accentGlow : AppShadow.card,
          ),
          child: selected
              ? const Icon(
                  Icons.inventory_2_rounded,
                  size: 17,
                  color: DriverColors.textOnAccent,
                )
              : null,
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.icon,
    required this.color,
    required this.semanticLabel,
  });

  final IconData icon;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: DriverColors.bgCard, width: 3),
          boxShadow: AppShadow.card,
        ),
        child: Icon(icon, size: 20, color: DriverColors.textOnAccent),
      ),
    );
  }
}
