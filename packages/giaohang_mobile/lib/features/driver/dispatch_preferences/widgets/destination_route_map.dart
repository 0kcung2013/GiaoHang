import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/services/osrm_service.dart';
import '../../../../core/widgets/delivery_map_markers.dart';
import '../../../../core/widgets/delivery_stop_marker.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import '../dispatch_preferences_strings.dart';

class DestinationRouteMap extends StatefulWidget {
  const DestinationRouteMap({
    super.key,
    required this.origin,
    this.destination,
    this.height = 280,
  }) : mapController = null,
       tileProvider = null,
       onTap = null;

  const DestinationRouteMap.picker({
    super.key,
    required this.origin,
    required this.destination,
    required MapController this.mapController,
    required ValueChanged<LatLng> this.onTap,
    this.tileProvider,
  }) : height = null;

  final LatLng? origin;
  final LatLng? destination;
  final MapController? mapController;
  final TileProvider? tileProvider;
  final ValueChanged<LatLng>? onTap;
  final double? height;
  @override
  State<DestinationRouteMap> createState() => _DestinationRouteMapState();
}

class _DestinationRouteMapState extends State<DestinationRouteMap> {
  Future<OsrmRouteResult?>? _route;
  LatLng? _lastOrigin;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(DestinationRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.destination != oldWidget.destination ||
        (widget.origin == null && oldWidget.origin != null) ||
        _lastOrigin == null ||
        (widget.origin != null &&
            const Distance().as(
                  LengthUnit.Meter,
                  _lastOrigin!,
                  widget.origin!,
                ) >
                100)) {
      _load();
    }
  }

  void _load() {
    _lastOrigin = widget.origin;
    final target = widget.destination;
    _route = target == null || widget.origin == null
        ? null
        : OsrmService().getRoute(
            startLat: widget.origin!.latitude,
            startLng: widget.origin!.longitude,
            endLat: target.latitude,
            endLng: target.longitude,
          );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<OsrmRouteResult?>(
    future: _route,
    builder: (context, snapshot) {
      final target = widget.destination;
      final origin = widget.origin;
      final controller = widget.mapController;
      final points = snapshot.connectionState == ConnectionState.done
          ? snapshot.data?.points ?? const <LatLng>[]
          : const <LatLng>[];
      final map = FlutterMap(
        key: controller == null ? ValueKey(target) : null,
        mapController: controller,
        options: MapOptions(
          initialCenter: target ?? origin ?? const LatLng(10.98, 106.65),
          initialZoom: controller == null ? 12 : 14,
          minZoom: controller == null ? null : 4,
          maxZoom: controller == null ? null : 19,
          initialCameraFit:
              controller != null || target == null || origin == null
              ? null
              : CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints([origin, target, ...points]),
                  padding: const EdgeInsets.all(32),
                  maxZoom: 16,
                ),
          onTap: widget.onTap == null
              ? null
              : (_, point) => widget.onTap!(point),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.datn.giaohang',
            tileProvider: widget.tileProvider,
          ),
          if (points.isNotEmpty)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: points,
                  color: DriverColors.routeLine,
                  strokeWidth: 5,
                ),
              ],
            ),
          MarkerLayer(
            markers: [
              if (origin != null) DeliveryMapMarkers.driver(origin),
              if (target != null)
                Marker(
                  point: target,
                  width: DeliveryStopMarker.width,
                  height: DeliveryStopMarker.height,
                  alignment: Alignment.center,
                  child: const IgnorePointer(
                    child: DeliveryStopMarker(
                      color: DriverColors.markerDrop,
                      badge: '',
                      label: DispatchPreferencesStrings.destinationField,
                    ),
                  ),
                ),
            ],
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: ColoredBox(
              color: DriverColors.bgCard.withValues(alpha: 0.92),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  DispatchPreferencesStrings.mapAttribution,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      );

      final routeStatus = switch (snapshot.connectionState) {
        ConnectionState.waiting when origin != null && target != null =>
          const LinearProgressIndicator(),
        ConnectionState.done
            when origin != null && target != null && snapshot.data == null =>
          TextButton.icon(
            onPressed: () => setState(_load),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(DispatchPreferencesStrings.routeError),
          ),
        _ => null,
      };

      if (controller == null) {
        return Column(
          children: [
            ClipRRect(
              borderRadius: DriverRadius.lg,
              child: SizedBox(height: widget.height, child: map),
            ),
            ?routeStatus,
          ],
        );
      }

      return LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            map,
            if (routeStatus != null)
              Align(
                alignment: Alignment.topCenter,
                child: Material(color: DriverColors.bgCard, child: routeStatus),
              ),
            Positioned(
              right: AppSpacing.md,
              bottom: AppSpacing.xl5,
              child: Column(
                children: [
                  if (constraints.maxHeight >= 220) ...[
                    _MapToolButton(
                      label: DispatchPreferencesStrings.zoomIn,
                      icon: Icons.add_rounded,
                      onPressed: () => controller.move(
                        controller.camera.center,
                        controller.camera.zoom + 1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _MapToolButton(
                      label: DispatchPreferencesStrings.zoomOut,
                      icon: Icons.remove_rounded,
                      onPressed: () => controller.move(
                        controller.camera.center,
                        controller.camera.zoom - 1,
                      ),
                    ),
                    if (origin != null) const SizedBox(height: AppSpacing.sm),
                  ],
                  if (origin != null && constraints.maxHeight >= 110)
                    _MapToolButton(
                      label: DispatchPreferencesStrings.recenterMap,
                      icon: Icons.my_location_rounded,
                      onPressed: () =>
                          controller.move(origin, controller.camera.zoom),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _MapToolButton extends StatelessWidget {
  const _MapToolButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: DriverColors.bgCard,
    elevation: 2,
    borderRadius: DriverRadius.md,
    child: SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        color: DriverColors.primary,
        icon: Icon(icon),
      ),
    ),
  );
}
