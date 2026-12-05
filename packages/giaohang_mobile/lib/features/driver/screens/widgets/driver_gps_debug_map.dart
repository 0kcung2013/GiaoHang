import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import 'driver_gps_debug_strings.dart';
import 'driver_ui_tokens.dart';

class DriverGpsDebugMap extends StatefulWidget {
  const DriverGpsDebugMap({
    super.key,
    required this.gpsPosition,
    required this.demoPosition,
    required this.hasOffset,
    this.tileProvider,
  });

  final LatLng gpsPosition;
  final LatLng demoPosition;
  final bool hasOffset;
  final TileProvider? tileProvider;

  @override
  State<DriverGpsDebugMap> createState() => _DriverGpsDebugMapState();
}

class _DriverGpsDebugMapState extends State<DriverGpsDebugMap> {
  static const _gpsZoom = 15.5;
  static const _gpsIcon = Icons.my_location_rounded;
  static const _demoIcon = Icons.local_shipping_rounded;
  final _controller = MapController();

  CameraFit? get _comparisonFit => widget.hasOffset
      ? CameraFit.bounds(
          bounds: LatLngBounds.fromPoints([
            widget.gpsPosition,
            widget.demoPosition,
          ]),
          padding: const EdgeInsets.fromLTRB(36, 36, 80, 52),
          maxZoom: 18,
        )
      : null;

  @override
  void didUpdateWidget(DriverGpsDebugMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.gpsPosition != oldWidget.gpsPosition ||
        widget.hasOffset != oldWidget.hasOffset ||
        (widget.hasOffset && widget.demoPosition != oldWidget.demoPosition)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showPositions();
      });
    }
  }

  void _showPositions() {
    final fit = _comparisonFit;
    if (fit == null) {
      _controller.move(widget.gpsPosition, _gpsZoom);
    } else {
      _controller.fitCamera(fit);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: widget.hasOffset
        ? DriverGpsDebugStrings.mapComparisonTitle
        : DriverGpsDebugStrings.mapTitle,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        border: Border.all(color: DriverColors.border),
        borderRadius: AppRadius.xl,
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: ClipRRect(
          borderRadius: AppRadius.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) => SizedBox(
                  height: (constraints.maxWidth * .8).clamp(216.0, 280.0),
                  child: _buildMap(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: [
                    const _LegendItem(
                      color: DriverColors.info,
                      icon: _gpsIcon,
                      label: DriverGpsDebugStrings.deviceGps,
                    ),
                    if (widget.hasOffset)
                      const _LegendItem(
                        color: DriverColors.accent,
                        icon: _demoIcon,
                        label: DriverGpsDebugStrings.demoPosition,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildMap() => FlutterMap(
    mapController: _controller,
    options: MapOptions(
      initialCenter: widget.gpsPosition,
      initialZoom: _gpsZoom,
      initialCameraFit: _comparisonFit,
      minZoom: 2,
      maxZoom: 19,
      backgroundColor: DriverColors.bgLight,
      interactionOptions: const InteractionOptions(
        flags:
            InteractiveFlag.drag |
            InteractiveFlag.pinchZoom |
            InteractiveFlag.pinchMove |
            InteractiveFlag.doubleTapZoom |
            InteractiveFlag.scrollWheelZoom,
      ),
    ),
    children: [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.datn.giaohang',
        maxNativeZoom: 19,
        tileProvider: widget.tileProvider,
      ),
      if (widget.hasOffset)
        PolylineLayer(
          polylines: [
            Polyline(
              points: [widget.gpsPosition, widget.demoPosition],
              color: DriverColors.textSecondary,
              pattern: StrokePattern.dashed(segments: const [5, 6]),
              strokeWidth: 2,
              borderStrokeWidth: 2,
              borderColor: DriverColors.bgCard,
            ),
          ],
        ),
      MarkerLayer(
        markers: [
          Marker(
            point: widget.gpsPosition,
            width: 36,
            height: 36,
            child: const _MapPin(icon: _gpsIcon, color: DriverColors.info),
          ),
          if (widget.hasOffset)
            Marker(
              point: widget.demoPosition,
              width: 36,
              height: 36,
              child: const _MapPin(icon: _demoIcon, color: DriverColors.accent),
            ),
        ],
      ),
      Align(
        alignment: Alignment.bottomLeft,
        child: ColoredBox(
          color: DriverColors.bgCard.withValues(alpha: .94),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              DriverGpsDebugStrings.mapAttribution,
              style: AppTextStyles.labelSmall.copyWith(
                color: DriverColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
      _MapControls(
        onReset: _showPositions,
        resetLabel: widget.hasOffset
            ? DriverGpsDebugStrings.fitPositions
            : DriverGpsDebugStrings.centerGps,
      ),
    ],
  );
}

class _MapControls extends StatelessWidget {
  const _MapControls({required this.onReset, required this.resetLabel});

  final VoidCallback onReset;
  final String resetLabel;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final controller = MapController.of(context);
    final zoomIn = camera.clampZoom(camera.zoom + 1);
    final zoomOut = camera.clampZoom(camera.zoom - 1);

    return Positioned(
      top: AppSpacing.md,
      right: AppSpacing.md,
      width: AppSpacing.xl5,
      child: Material(
        color: DriverColors.bgCard,
        shadowColor: DriverColors.primary.withValues(alpha: .22),
        elevation: 4,
        borderRadius: AppRadius.md,
        clipBehavior: Clip.antiAlias,
        child: IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              minimumSize: const Size.square(AppSpacing.xl5),
              visualDensity: VisualDensity.standard,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IconButton(
                tooltip: DriverGpsDebugStrings.zoomIn,
                color: DriverColors.primary,
                icon: const Icon(Icons.add_rounded),
                onPressed: zoomIn > camera.zoom
                    ? () => controller.move(camera.center, zoomIn)
                    : null,
              ),
              const Divider(height: 1, color: DriverColors.border),
              IconButton(
                tooltip: DriverGpsDebugStrings.zoomOut,
                color: DriverColors.primary,
                icon: const Icon(Icons.remove_rounded),
                onPressed: zoomOut < camera.zoom
                    ? () => controller.move(camera.center, zoomOut)
                    : null,
              ),
              const Divider(height: 1, color: DriverColors.border),
              IconButton(
                tooltip: resetLabel,
                color: DriverColors.accentInk,
                icon: const Icon(Icons.fit_screen_rounded),
                onPressed: onReset,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: DriverColors.bgCard, width: 3),
      boxShadow: AppShadow.card,
    ),
    child: Icon(icon, color: DriverColors.primary, size: 19),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.icon,
    required this.label,
  });

  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: .18),
          borderRadius: AppRadius.sm,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Icon(icon, color: DriverColors.primary, size: 15),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: DriverColors.primary,
          ),
        ),
      ),
    ],
  );
}
