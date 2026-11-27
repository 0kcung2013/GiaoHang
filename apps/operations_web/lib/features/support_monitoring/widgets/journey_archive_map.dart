import 'journey_map_tiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../constants/journey_palette.dart';
import '../constants/journey_strings.dart';
import '../models/archived_journey_order.dart';
import 'journey_empty_state.dart';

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
          child: IconButton.filled(
            tooltip: order.trackingCode,
            style: IconButton.styleFrom(
              backgroundColor: JourneyPalette.accent,
              foregroundColor: JourneyPalette.workspaceBg,
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.inventory_2_outlined, size: 18),
            onPressed: () => onSelect(order.id),
          ),
        ),
      );
    }
    if (markers.isEmpty) {
      return const JourneyEmptyState(
        title: JourneyStrings.choose,
        subtitle: JourneyStrings.chooseHint,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: JourneyPalette.cardBg,
            padding: const EdgeInsets.all(16),
            child: const Text(
              JourneyStrings.pickupMap,
              style: TextStyle(
                color: JourneyPalette.ink,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: FlutterMap(
              key: ValueKey(Object.hashAll(markers.map((m) => m.point))),
              options: MapOptions(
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
