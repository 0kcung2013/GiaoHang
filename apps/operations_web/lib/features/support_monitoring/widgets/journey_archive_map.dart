import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/journey_strings.dart';
import '../models/archived_journey_order.dart';
import 'journey_empty_state.dart';
import 'journey_map_tiles.dart';

class JourneyArchiveMap extends StatelessWidget {
  const JourneyArchiveMap({
    required this.items,
    required this.onSelect,
    this.tileProvider,
    super.key,
  });
  final List<ArchivedJourneyOrder> items;
  final ValueChanged<String> onSelect;
  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];
    for (final item in items) {
      final order = item.order;
      final lat = order.pickupLat, lng = order.pickupLng;
      if (lat == null ||
          lng == null ||
          !lat.isFinite ||
          !lng.isFinite ||
          lat.abs() > 85 ||
          lng.abs() > 180) {
        continue;
      }
      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: 36,
          height: 36,
          child: IconButton.filled(
            tooltip: order.trackingCode,
            style: IconButton.styleFrom(
              backgroundColor: SupportWorkColors.panel,
              foregroundColor: SupportWorkColors.cyan,
              side: const BorderSide(color: SupportWorkColors.cyan, width: 1.5),
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(CupertinoIcons.cube_box, size: 16),
            onPressed: () => onSelect(order.id),
          ),
        ),
      );
    }
    if (markers.isEmpty) {
      return const SupportWorkPanel(
        child: JourneyEmptyState(
          title: JourneyStrings.choose,
          subtitle: JourneyStrings.chooseHint,
        ),
      );
    }
    return SupportWorkPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: SupportWorkColors.panel,
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.map,
                  size: 16,
                  color: SupportWorkColors.cyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    JourneyStrings.pickupMap,
                    style: SupportWorkText.sans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
                  ),
                ),
                Text(
                  '${markers.length} điểm',
                  style: SupportWorkText.mono(
                    fontSize: 12,
                    color: SupportWorkColors.cyan,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              key: ValueKey(Object.hashAll(markers.map((m) => m.point))),
              options: MapOptions(
                backgroundColor: SupportWorkColors.bgPage,
                initialCenter: markers.first.point,
                initialZoom: 14,
                initialCameraFit: CameraFit.coordinates(
                  coordinates: markers.map((m) => m.point).toList(),
                  padding: const EdgeInsets.all(50),
                  maxZoom: 15,
                ),
              ),
              children: [
                JourneyMapTiles(tileProvider: tileProvider),
                MarkerLayer(markers: markers),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
