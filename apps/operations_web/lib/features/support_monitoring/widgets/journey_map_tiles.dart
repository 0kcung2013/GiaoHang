import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../constants/journey_palette.dart';

class JourneyMapTiles extends StatelessWidget {
  const JourneyMapTiles({this.tileProvider, super.key});
  final TileProvider? tileProvider;

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: JourneyPalette.mapFilter,
    child: TileLayer(
      tileProvider: tileProvider,
      urlTemplate: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
      fallbackUrl: 'https://a.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.datn.giaohang.operations',
      maxNativeZoom: 19,
      evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
    ),
  );
}
