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
      backgroundColor: const Color(0xF0041226),
      foregroundColor: ReviewHudColors.cyan,
      side: const BorderSide(color: ReviewHudColors.borderStrong),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!fullExtent)
          CustomPaint(
            size: const Size(76, 40),
            painter: _DetachedBoundaryPainter(detached.bounds, detached.rings),
          ),
        Text(
          fullExtent
              ? AdminTwinStrings.provinceMainland
              : AdminTwinStrings.provinceFullExtent,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

/// Ô định vị vị trí của tỉnh đang tách riêng trên bản đồ tổng thể Việt Nam (góc trái dưới).
class VietnamNationwideMiniInset extends StatelessWidget {
  const VietnamNationwideMiniInset({
    super.key,
    required this.selectedCode,
    required this.onTap,
  });

  final String selectedCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: AdminTwinStrings.backToNational,
    child: Material(
      color: const Color(0xEB041124),
      borderRadius: BorderRadius.circular(7),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('vietnam-map-mini-national'),
        onTap: onTap,
        hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.14),
        child: Container(
          width: 78,
          padding: const EdgeInsets.fromLTRB(5, 5, 5, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: ReviewHudColors.cyan.withValues(alpha: 0.36),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'TOÀN QUỐC',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: ReviewHudColors.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              CustomPaint(
                size: const Size(64, 86),
                painter: _MiniNationwidePainter(selectedCode),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _MiniNationwidePainter extends CustomPainter {
  const _MiniNationwidePainter(this.selectedCode);

  final String selectedCode;

  @override
  void paint(Canvas canvas, Size size) {
    const spanLng = vietnamMaxLng - vietnamMinLng;
    const spanLat = vietnamMaxLat - vietnamMinLat;
    const cosLat = 0.961;
    final scale = math.min(
      (size.width - 6) / (spanLng * cosLat),
      (size.height - 6) / spanLat,
    );
    const midLng = (vietnamMinLng + vietnamMaxLng) / 2;
    const midLat = (vietnamMinLat + vietnamMaxLat) / 2;

    Offset proj(double lng, double lat) => Offset(
      size.width / 2 + (lng - midLng) * cosLat * scale,
      size.height / 2 - (lat - midLat) * scale,
    );

    VietnamProvinceGeo? selectedGeo;
    for (final p in vietnamProvincesGeo) {
      final isSel = p.code == selectedCode;
      if (isSel) selectedGeo = p;
      final path = Path();
      for (final ring in p.rings) {
        if (ring.length < 6) continue;
        final first = proj(ring[0], ring[1]);
        path.moveTo(first.dx, first.dy);
        for (var i = 2; i < ring.length; i += 2) {
          final pt = proj(ring[i], ring[i + 1]);
          path.lineTo(pt.dx, pt.dy);
        }
        path.close();
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = isSel
              ? const Color(0xFFFFC13B)
              : const Color(0xAA0E4568),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = isSel
              ? Colors.white
              : ReviewHudColors.cyan.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSel ? 1.1 : 0.35,
      );
    }

    if (selectedGeo != null) {
      final c = proj(selectedGeo.centerLng, selectedGeo.centerLat);
      canvas.drawCircle(
        c,
        6.0,
        Paint()
          ..color = const Color(0xCCFFC13B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniNationwidePainter old) =>
      old.selectedCode != selectedCode;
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
