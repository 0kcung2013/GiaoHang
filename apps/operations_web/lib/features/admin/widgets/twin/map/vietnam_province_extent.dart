import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import 'vietnam_provinces_geo.dart';

class VietnamProvinceExtent {
  const VietnamProvinceExtent._(this.main, this.detached);

  static final _cache = <String, VietnamProvinceExtent>{};

  factory VietnamProvinceExtent.forProvince(VietnamProvinceGeo province) =>
      _cache.putIfAbsent(province.code, () => _measure(province));

  final Rect main;
  final ({Rect bounds, List<List<double>> rings})? detached;

  static VietnamProvinceExtent _measure(VietnamProvinceGeo province) {
    final regions = [
      for (final ring in province.rings)
        if (ring.length >= 6) (bounds: _bounds(ring), ring: ring),
    ];
    final full = Rect.fromLTRB(
      province.minLng,
      province.minLat,
      province.maxLng,
      province.maxLat,
    );
    if (regions.length < 2) return VietnamProvinceExtent._(full, null);

    final largest = regions.reduce(
      (a, b) =>
          a.bounds.width * a.bounds.height >= b.bounds.width * b.bounds.height
          ? a
          : b,
    );
    final near = largest.bounds.inflate(
      0.3 * math.max(largest.bounds.width, largest.bounds.height),
    );
    var main = largest.bounds;
    Rect? offshore;
    final rings = <List<double>>[];
    for (final region in regions) {
      if (near.overlaps(region.bounds)) {
        main = main.expandToInclude(region.bounds);
      } else {
        offshore = offshore?.expandToInclude(region.bounds) ?? region.bounds;
        rings.add(region.ring);
      }
    }
    if (offshore == null || offshore.isEmpty) {
      return VietnamProvinceExtent._(full, null);
    }
    return VietnamProvinceExtent._(main, (bounds: offshore, rings: rings));
  }

  static Rect _bounds(List<double> ring) {
    var left = ring[0], right = left, top = ring[1], bottom = top;
    for (var i = 2; i < ring.length; i += 2) {
      left = math.min(left, ring[i]);
      right = math.max(right, ring[i]);
      top = math.min(top, ring[i + 1]);
      bottom = math.max(bottom, ring[i + 1]);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

class VietnamProvinceMapInset extends StatelessWidget {
  const VietnamProvinceMapInset({
    super.key,
    required this.detached,
    required this.fullExtent,
    required this.onToggle,
  });

  final ({Rect bounds, List<List<double>> rings}) detached;
  final bool fullExtent;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    key: const ValueKey('vietnam-map-toggle-extent'),
    onPressed: onToggle,
    style: OutlinedButton.styleFrom(
      backgroundColor: const Color(0xF0071D34),
      foregroundColor: ReviewHudColors.cyan,
      side: const BorderSide(color: ReviewHudColors.borderStrong),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!fullExtent)
          CustomPaint(
            size: const Size(74, 39),
            painter: _DetachedBoundaryPainter(detached.bounds, detached.rings),
          ),
        Text(
          fullExtent
              ? AdminTwinStrings.provinceMainland
              : AdminTwinStrings.provinceFullExtent,
          style: const TextStyle(fontSize: 10),
        ),
      ],
    ),
  );
}

class _DetachedBoundaryPainter extends CustomPainter {
  const _DetachedBoundaryPainter(this.bounds, this.rings);

  final Rect bounds;
  final List<List<double>> rings;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      (size.width - 8) / bounds.width,
      (size.height - 8) / bounds.height,
    );
    final path = Path();
    for (final ring in rings) {
      for (var i = 0; i < ring.length; i += 2) {
        final x = size.width / 2 + (ring[i] - bounds.center.dx) * scale;
        final y = size.height / 2 - (ring[i + 1] - bounds.center.dy) * scale;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
    }
    canvas.drawPath(path, Paint()..color = const Color(0xFF185C79));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF86E8FC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_DetachedBoundaryPainter old) =>
      old.bounds != bounds || old.rings != rings;
}
