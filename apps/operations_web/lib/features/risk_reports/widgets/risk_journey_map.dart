import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_monitoring/widgets/journey_map_tiles.dart';
import '../constants/risk_journey_strings.dart';
import '../models/risk_journey.dart';
import '../models/risk_report.dart';

class RiskJourneyMap extends StatefulWidget {
  RiskJourneyMap({
    required RiskReport report,
    required this.journey,
    this.tileProvider,
    this.darkStyle = false,
    super.key,
  }) : order = report.order,
       eventTime = report.createdAt;
  const RiskJourneyMap.forOrder({
    required this.order,
    required this.eventTime,
    required this.journey,
    this.tileProvider,
    this.darkStyle = false,
    super.key,
  });
  final RiskOrderSummary order;
  final DateTime eventTime;
  final RiskJourney journey;
  final TileProvider? tileProvider;
  final bool darkStyle;
  @override
  State<RiskJourneyMap> createState() => _RiskJourneyMapState();
}

class _RiskJourneyMapState extends State<RiskJourneyMap> {
  final controller = MapController();
  late int selected = widget.journey.closestIndex(widget.eventTime);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.darkStyle;
    final order = widget.order;
    final points = widget.journey.points;
    final pickup = order.pickupLat == null || order.pickupLng == null
        ? null
        : LatLng(order.pickupLat!, order.pickupLng!);
    final drop = order.deliveryLat == null || order.deliveryLng == null
        ? null
        : LatLng(order.deliveryLat!, order.deliveryLng!);
    final bounds = [?pickup, ?drop, ...points.map((p) => p.position)];

    final mapView = FlutterMap(
      mapController: controller,
      options: MapOptions(
        backgroundColor: dark
            ? SupportWorkColors.bgPage
            : const Color(0xFFE0E0E0),
        initialCenter: bounds.isEmpty
            ? const LatLng(10.776, 106.7)
            : bounds.first,
        initialZoom: 15,
        initialCameraFit: bounds.length > 1
            ? CameraFit.coordinates(
                coordinates: bounds,
                padding: const EdgeInsets.all(48),
                maxZoom: 17,
              )
            : null,
      ),
      children: [
        if (dark)
          JourneyMapTiles(tileProvider: widget.tileProvider)
        else
          TileLayer(
            tileProvider: widget.tileProvider,
            urlTemplate: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
            fallbackUrl:
                'https://a.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.datn.giaohang.operations',
            maxNativeZoom: 19,
            evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
          ),
        PolylineLayer(
          polylines: [
            for (final segment in widget.journey.segments)
              if (segment.length > 1)
                Polyline(
                  points: segment,
                  color: dark ? SupportWorkColors.cyan : AppColors.routeLine,
                  strokeWidth: dark ? 3.5 : 5,
                  pattern: dark
                      ? StrokePattern.dashed(segments: const [10, 6])
                      : const StrokePattern.solid(),
                ),
          ],
        ),
        MarkerLayer(
          markers: [
            if (pickup != null)
              _marker(
                pickup,
                dark ? CupertinoIcons.cube_box_fill : Icons.inventory_2_rounded,
                dark ? SupportWorkColors.cyan : AppColors.markerPickup,
                RiskJourneyStrings.pickup,
                dark: dark,
              ),
            if (drop != null)
              _marker(
                drop,
                dark ? CupertinoIcons.flag_fill : Icons.flag_rounded,
                dark ? SupportWorkColors.cyan : AppColors.markerDrop,
                RiskJourneyStrings.delivery,
                dark: dark,
              ),
            if (points.isNotEmpty)
              _marker(
                points[selected].position,
                dark ? CupertinoIcons.location_fill : Icons.navigation_rounded,
                dark ? SupportWorkColors.success : AppColors.markerDriver,
                RiskJourneyStrings.selected,
                dark: dark,
              ),
          ],
        ),
        const RichAttributionWidget(
          attributions: [
            TextSourceAttribution('© OpenStreetMap contributors'),
          ],
        ),
      ],
    );

    if (dark) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: SupportWorkColors.bgPage,
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(color: SupportWorkColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: mapView,
            ),
          ),
          if (points.length > 1)
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: SupportWorkColors.cyan,
                inactiveTrackColor: SupportWorkColors.border,
                thumbColor: SupportWorkColors.cyan,
                overlayColor: SupportWorkColors.cyanSoft,
                trackHeight: 3,
              ),
              child: Slider(
                value: selected.toDouble(),
                max: (points.length - 1).toDouble(),
                divisions: points.length - 1,
                onChanged: (value) {
                  setState(() => selected = value.round());
                  controller.move(
                    points[selected].position,
                    controller.camera.zoom,
                  );
                },
              ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: SupportWorkColors.bgPage,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.border),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (points.isNotEmpty)
                  Text(
                    RiskJourneyStrings.timeline(
                      points[selected].time,
                      points.last.time,
                    ),
                    style: SupportWorkText.mono(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                Text(
                  RiskJourneyStrings.summary(
                    points.length,
                    widget.journey.segments.length,
                  ),
                  style: SupportWorkText.mono(
                    fontSize: 11.5,
                    color: SupportWorkColors.cyan,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  RiskJourneyStrings.legend,
                  style: SupportWorkText.sans(
                    fontSize: 11.5,
                    color: SupportWorkColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (widget.journey.unavailableChunks > 0) ...[
            const SizedBox(height: 6),
            Text(
              RiskJourneyStrings.partial(widget.journey.unavailableChunks),
              style: SupportWorkText.sans(
                fontSize: 12,
                color: SupportWorkColors.warning,
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          RiskJourneyStrings.summary(
            points.length,
            widget.journey.segments.length,
          ),
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(child: mapView),
        if (points.isNotEmpty) ...[
          Text(
            RiskJourneyStrings.timeline(
              points[selected].time,
              points.last.time,
            ),
            style: AppTextStyles.bodySmall,
          ),
          if (points.length > 1)
            Slider(
              value: selected.toDouble(),
              max: (points.length - 1).toDouble(),
              divisions: points.length - 1,
              activeColor: AppColors.accent,
              onChanged: (value) {
                setState(() => selected = value.round());
                controller.move(
                  points[selected].position,
                  controller.camera.zoom,
                );
              },
            ),
        ],
        Text(RiskJourneyStrings.legend, style: AppTextStyles.bodySmall),
        if (widget.journey.unavailableChunks > 0)
          Text(
            RiskJourneyStrings.partial(widget.journey.unavailableChunks),
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning),
          ),
      ],
    );
  }

  Marker _marker(
    LatLng point,
    IconData icon,
    Color color,
    String label, {
    bool dark = false,
  }) => Marker(
    point: point,
    width: dark ? 34 : 44,
    height: dark ? 34 : 44,
    child: Tooltip(
      message: label,
      child: dark
          ? Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: SupportWorkColors.panel,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Icon(icon, color: color, size: 16),
            )
          : Icon(icon, color: color, size: 32),
    ),
  );
}
