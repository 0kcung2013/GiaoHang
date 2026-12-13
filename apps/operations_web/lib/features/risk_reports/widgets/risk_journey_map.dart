import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_monitoring/widgets/journey_map_tiles.dart';
import '../constants/risk_journey_strings.dart';
import '../models/risk_journey.dart';
import '../models/risk_report.dart';
import 'journey_endpoint_pin.dart';
import 'risk_journey_map_controls.dart';

class RiskJourneyMap extends StatefulWidget {
  RiskJourneyMap({
    required RiskReport report,
    required this.journey,
    this.tileProvider,
    this.darkStyle = false,
    super.key,
  }) : order = report.order,
       eventTime = report.createdAt,
       mapHeight = null,
       onScrub = null;

  const RiskJourneyMap.forOrder({
    required this.order,
    required this.journey,
    this.eventTime,
    this.tileProvider,
    this.darkStyle = false,
    this.mapHeight,
    this.onScrub,
    super.key,
  });

  final RiskOrderSummary order;
  final DateTime? eventTime;
  final RiskJourney journey;
  final TileProvider? tileProvider;
  final bool darkStyle;
  final double? mapHeight;
  final VoidCallback? onScrub;

  @override
  State<RiskJourneyMap> createState() => _RiskJourneyMapState();
}

class _RiskJourneyMapState extends State<RiskJourneyMap> {
  static const _defaultCenter = LatLng(10.776, 106.7);
  static const _routeColor = Color(0xFF2563EB);

  final _controller = MapController();
  late int _selected = switch (widget.eventTime) {
    final time? => widget.journey.closestIndex(time),
    null =>
      widget.journey.points.isEmpty ? 0 : widget.journey.points.length - 1,
  };

  @override
  void didUpdateWidget(covariant RiskJourneyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final eventTime = widget.eventTime;
    if (eventTime == null || oldWidget.eventTime == eventTime) return;
    _selected = widget.journey.closestIndex(eventTime);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.journey.points.isNotEmpty) _centerSample();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _centerSample() => _controller.move(
    widget.journey.points[_selected].position,
    _controller.camera.zoom,
  );

  void _selectSample(int index) {
    setState(() => _selected = index);
    _centerSample();
    widget.onScrub?.call();
  }

  CameraFit? _fit(List<LatLng> bounds) => bounds.length > 1
      ? CameraFit.coordinates(
          coordinates: bounds,
          padding: const EdgeInsets.fromLTRB(48, 60, 48, 40),
          maxZoom: 17,
        )
      : null;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final points = widget.journey.points;
    final pickup = order.pickupLat == null || order.pickupLng == null
        ? null
        : LatLng(order.pickupLat!, order.pickupLng!);
    final delivery = order.deliveryLat == null || order.deliveryLng == null
        ? null
        : LatLng(order.deliveryLat!, order.deliveryLng!);
    final bounds = [
      ?pickup,
      ?delivery,
      ...points.map((point) => point.position),
    ];
    final center = bounds.firstOrNull ?? _defaultCenter;
    final fit = _fit(bounds);
    final routeColor = widget.darkStyle ? SupportWorkColors.cyan : _routeColor;

    final map = Stack(
      fit: StackFit.expand,
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            backgroundColor: SupportWorkColors.panelElevated,
            initialCenter: center,
            initialZoom: 15,
            initialCameraFit: fit,
          ),
          children: [
            JourneyMapTiles(tileProvider: widget.tileProvider),
            PolylineLayer(
              polylines: [
                for (final segment in widget.journey.segments)
                  if (segment.length > 1)
                    Polyline(
                      points: segment,
                      color: routeColor,
                      strokeWidth: 4,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                      pattern: widget.darkStyle
                          ? StrokePattern.dashed(segments: const [10, 6])
                          : const StrokePattern.solid(),
                    ),
              ],
            ),
            MarkerLayer(
              markers: [
                if (pickup != null)
                  _endpointMarker(pickup, JourneyEndpoint.pickup),
                if (delivery != null)
                  _endpointMarker(delivery, JourneyEndpoint.delivery),
                if (points.isNotEmpty)
                  Marker(
                    point: points[_selected].position,
                    width: 24,
                    height: 24,
                    child: const Tooltip(
                      message: RiskJourneyStrings.selected,
                      child: JourneySampleDot(),
                    ),
                  ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
        if (bounds.isNotEmpty)
          PositionedDirectional(
            top: 10,
            end: 10,
            child: IconButton(
              tooltip: RiskJourneyStrings.fitMap,
              onPressed: () {
                if (fit == null) {
                  _controller.move(center, 15);
                } else {
                  _controller.fitCamera(fit);
                }
              },
              style: IconButton.styleFrom(
                backgroundColor: SupportWorkColors.panel,
                foregroundColor: SupportWorkColors.text,
                side: const BorderSide(color: SupportWorkColors.borderStrong),
                shape: const RoundedRectangleBorder(
                  borderRadius: SupportWorkRadius.controlBorder,
                ),
              ),
              icon: const Icon(Icons.fit_screen_rounded, size: 20),
            ),
          ),
      ],
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RiskJourneyMapHeading(
            samples: points.length,
            segments: widget.journey.segments.length,
          ),
          if (widget.mapHeight case final height?)
            SizedBox(height: height, child: map)
          else
            Expanded(child: map),
          RiskJourneyMapControls(
            points: points,
            selected: _selected,
            onSelect: _selectSample,
            showPickup: pickup != null,
            showDelivery: delivery != null,
            routeColor: routeColor,
            segments: widget.journey.segments.length,
            unavailableChunks: widget.journey.unavailableChunks,
          ),
        ],
      ),
    );
  }

  Marker _endpointMarker(LatLng position, JourneyEndpoint endpoint) => Marker(
    point: position,
    width: 43,
    height: 43,
    alignment: Alignment.topCenter,
    child: Tooltip(
      message: endpoint.label,
      child: JourneyEndpointPin(endpoint, size: 43),
    ),
  );
}
