import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import 'vietnam_provinces_geo.dart';

/// Phép chiếu tọa độ địa lý Việt Nam lên Canvas, hỗ trợ phóng mượt vào từng tỉnh.
class VietnamMapProjection {
  VietnamMapProjection({
    required this.size,
    required this.centerLng,
    required this.centerLat,
    required this.spanLng,
    required this.spanLat,
    this.padding = const EdgeInsets.fromLTRB(26, 26, 26, 30),
  }) {
    final cosLat = math.cos(centerLat * math.pi / 180.0);
    _cosLat = cosLat.clamp(0.4, 1.0);
    final usableW = math.max(40.0, size.width - padding.horizontal);
    final usableH = math.max(40.0, size.height - padding.vertical);
    final scaleX = usableW / math.max(0.05, spanLng * _cosLat);
    final scaleY = usableH / math.max(0.05, spanLat);
    scale = math.min(scaleX, scaleY);
    originX = padding.left + usableW / 2;
    originY = padding.top + usableH / 2;
  }

  final Size size;
  final double centerLng;
  final double centerLat;
  final double spanLng;
  final double spanLat;
  final EdgeInsets padding;

  late final double _cosLat;
  late final double scale;
  late final double originX;
  late final double originY;

  Offset project(double lng, double lat) => Offset(
    originX + (lng - centerLng) * _cosLat * scale,
    originY - (lat - centerLat) * scale,
  );

  (double lng, double lat) unproject(Offset screen) => (
    centerLng + (screen.dx - originX) / (_cosLat * scale),
    centerLat - (screen.dy - originY) / scale,
  );

  bool sameCameraAs(VietnamMapProjection other) =>
      size == other.size &&
      (centerLng - other.centerLng).abs() < 1e-6 &&
      (centerLat - other.centerLat).abs() < 1e-6 &&
      (spanLng - other.spanLng).abs() < 1e-6 &&
      (spanLat - other.spanLat).abs() < 1e-6;

  static ({double cLng, double cLat, double sLng, double sLat})
  nationwideCamera() => (cLng: 106.72, cLat: 16.05, sLng: 9.8, sLat: 15.65);

  static ({double cLng, double cLat, double sLng, double sLat}) provinceCamera(
    VietnamProvinceGeo p, {
    Rect? bounds,
  }) {
    final extent =
        bounds ?? Rect.fromLTRB(p.minLng, p.minLat, p.maxLng, p.maxLat);
    final rawW = math.max(0.32, extent.width);
    final rawH = math.max(0.32, extent.height);
    return (
      cLng: extent.center.dx,
      cLat: extent.center.dy,
      sLng: rawW * 1.25,
      sLat: rawH * 1.25,
    );
  }
}

/// Bộ nhớ đệm Path 34 tỉnh theo phép chiếu hiện tại để rê chuột/chọn điểm không chiếu lại 3.430 đỉnh.
class VietnamMapPathCache {
  VietnamMapProjection? _projection;
  String? _scope;
  Map<String, Path> provincePaths = const {};
  Path nationwidePath = Path();

  void ensureFor(VietnamMapProjection projection, {String? scope}) {
    if (_scope == scope && _projection?.sameCameraAs(projection) == true) {
      return;
    }
    _projection = projection;
    _scope = scope;
    final map = <String, Path>{};
    final all = Path();
    // Ch?a kho?ng ??n 3D, vi?n v? b?ng khi m?t t?nh s?t m?p khung.
    final paintBounds = (Offset.zero & projection.size).inflate(36);
    for (final province in vietnamProvincesGeo) {
      if (scope != null && province.code != scope) continue;
      final provinceBounds = Rect.fromPoints(
        projection.project(province.minLng, province.maxLat),
        projection.project(province.maxLng, province.minLat),
      );
      if (!provinceBounds.overlaps(paintBounds)) continue;
      final path = Path();
      for (final ring in province.rings) {
        final count = ring.length ~/ 2;
        if (count < 3) continue;
        final first = projection.project(ring[0], ring[1]);
        path.moveTo(first.dx, first.dy);
        for (var i = 1; i < count; i++) {
          final pt = projection.project(ring[i * 2], ring[i * 2 + 1]);
          path.lineTo(pt.dx, pt.dy);
        }
        path.close();
      }
      map[province.code] = path;
      all.addPath(path, Offset.zero);
    }
    provincePaths = map;
    nationwidePath = all;
  }
}

/// Ph?n h?i r? chu?t ch? v? ???ng bi?n c?a t?nh hi?n t?i.
class VietnamMapHoverPainter extends CustomPainter {
  VietnamMapHoverPainter({
    required this.projection,
    required this.pathCache,
    required this.selectedCode,
    required this.hover,
  }) : super(repaint: hover);

  final VietnamMapProjection projection;
  final VietnamMapPathCache pathCache;
  final String? selectedCode;
  final ValueListenable<({String code, Offset position})?> hover;

  @override
  void paint(Canvas canvas, Size size) {
    final code = hover.value?.code;
    if (code == null || code == selectedCode) return;
    pathCache.ensureFor(projection);
    final path = pathCache.provincePaths[code];
    if (path == null) return;
    canvas.drawPath(path, Paint()..color = const Color(0x2400DAFF));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFB5FCFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant VietnamMapHoverPainter old) =>
      old.hover != hover ||
      old.selectedCode != selectedCode ||
      !old.projection.sameCameraAs(projection);
}

/// CustomPainter vẽ bản đồ Việt Nam 3D phát sáng kiểu Big-Screen Sci-Fi:
/// - Không dùng MaskFilter.blur / TextStyle.shadows blur nặng GPU trên Web CanvasKit.
/// - Dùng VietnamMapPathCache để giữ mượt 60fps khi rê chuột & chuyển tỉnh.
class Vietnam3DMapPainter extends CustomPainter {
  Vietnam3DMapPainter({
    required this.statsByCode,
    required this.projection,
    required this.pathCache,
    required this.selectedCode,
    required this.layerFilter,
    required this.selectedPoint,
    required this.isWide,
    this.isolateProvince = false,
    this.neighborAlpha = 1.0,
    this.focusProgress = 1.0,
  });

  final Map<String, VietnamProvinceStats> statsByCode;
  final VietnamMapProjection projection;
  final VietnamMapPathCache pathCache;
  final String? selectedCode;
  final AdminTwinPointKind? layerFilter;
  final AdminTwinPoint? selectedPoint;
  final bool isWide;
  final bool isolateProvince;
  final double neighborAlpha;
  final double focusProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.51);
    _paintHolographicBackdrop(canvas, size, center);

    final hideNeighbors = isolateProvince && neighborAlpha <= 0.01;
    pathCache.ensureFor(
      projection,
      scope: hideNeighbors ? selectedCode : null,
    );
    final provincePaths = pathCache.provincePaths;
    final nationwidePath = pathCache.nationwidePath;

    var maxActivity = 1;
    for (final p in vietnamProvincesGeo) {
      final s = statsByCode[p.code];
      if (s != null && s.totalActivity > maxActivity) {
        maxActivity = s.totalActivity;
      }
    }

    final focused = selectedCode != null;

    if (!focused) {
      _paint3DExtrusion(
        canvas,
        nationwidePath,
        layers: 5,
        stepX: 0.55,
        stepY: 2.5,
      );
      _paintOuterNeonContour(canvas, nationwidePath, intensity: 1.0);
    }

    if (!hideNeighbors) {
      final useSaveLayer = isolateProvince && neighborAlpha < 0.99;
      if (useSaveLayer) {
        canvas.saveLayer(
          Offset.zero & size,
          Paint()
            ..color = Colors.white.withValues(
              alpha: neighborAlpha.clamp(0.0, 1.0),
            ),
        );
      }
      for (final p in vietnamProvincesGeo) {
        if (p.code == selectedCode) continue;
        final path = provincePaths[p.code];
        if (path == null) continue;
        final stats = statsByCode[p.code]!;
        _paintProvincePolygon(
          canvas,
          path,
          stats: stats,
          maxActivity: maxActivity,
          dimmed: focused,
        );
      }
      if (useSaveLayer) canvas.restore();
    }

    if (selectedCode != null && provincePaths.containsKey(selectedCode)) {
      final selPath = provincePaths[selectedCode]!;
      final lift = -7.5 * focusProgress.clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(0, lift);
      _paint3DExtrusion(
        canvas,
        selPath,
        layers: isolateProvince ? 10 : 8,
        stepX: 0.62,
        stepY: 2.35,
        brightTint: true,
      );
      _paintSelectedProvinceSurface(canvas, selPath);
      _paintOuterNeonContour(canvas, selPath, intensity: 1.3);
      canvas.restore();
    }

    if (selectedCode case final code?) {
      final pinAlpha = focusProgress.clamp(0.0, 1.0);
      _paintFocusedProvincePoints(canvas, statsByCode[code]!, alpha: pinAlpha);
      if (!isolateProvince) _paintNeighborLabels(canvas, code, alpha: 0.85);
    } else {
      _paintArchipelagos(canvas, alpha: 1.0);
      _paintNationalBeaconsAndLabels(canvas, alpha: 1.0);
    }
  }

  void _paintHolographicBackdrop(Canvas canvas, Size size, Offset center) {
    final maxR = math.min(size.width, size.height) * 0.54;
    canvas.drawCircle(
      center,
      maxR * 1.15,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0x2B00D8FF),
            Color(0x14006FA6),
            Color(0x00020A19),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: maxR * 1.15)),
    );

    final gridPaint = Paint()
      ..color = const Color(0x1200D4FF)
      ..strokeWidth = 0.7;
    for (var lat = 8.0; lat <= 24.0; lat += 2.0) {
      final p1 = projection.project(101.0, lat);
      final p2 = projection.project(115.5, lat);
      if (p1.dy >= 0 && p1.dy <= size.height) {
        canvas.drawLine(Offset(0, p1.dy), Offset(size.width, p2.dy), gridPaint);
      }
    }
    for (var lng = 102.0; lng <= 114.0; lng += 2.0) {
      final p1 = projection.project(lng, 24.5);
      final p2 = projection.project(lng, 7.5);
      if (p1.dx >= 0 && p1.dx <= size.width) {
        canvas.drawLine(
          Offset(p1.dx, 0),
          Offset(p2.dx, size.height),
          gridPaint,
        );
      }
    }

    canvas.save();
    canvas.translate(center.dx, center.dy + 12);
    canvas.scale(1.0, 0.76);

    final ringRadii = [maxR * 0.42, maxR * 0.68, maxR * 0.90, maxR * 1.05];
    for (var i = 0; i < ringRadii.length; i++) {
      final r = ringRadii[i];
      canvas.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..color = ReviewHudColors.cyan.withValues(
            alpha: i == 2 ? 0.22 : (i == 3 ? 0.10 : 0.14),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 2 ? 1.4 : 0.9,
      );
    }

    final tickR1 = maxR * 0.87;
    final tickR2 = maxR * 0.93;
    for (var i = 0; i < 60; i++) {
      final a = (i / 60.0) * math.pi * 2;
      final major = i % 5 == 0;
      final rIn = major ? tickR1 - 4 : tickR1;
      canvas.drawLine(
        Offset(math.cos(a) * rIn, math.sin(a) * rIn),
        Offset(math.cos(a) * tickR2, math.sin(a) * tickR2),
        Paint()
          ..color = ReviewHudColors.cyan.withValues(alpha: major ? 0.36 : 0.16)
          ..strokeWidth = major ? 1.5 : 0.8,
      );
    }

    final arcRect = Rect.fromCircle(center: Offset.zero, radius: maxR * 0.90);
    canvas.drawArc(
      arcRect,
      -0.6,
      math.pi * 0.38,
      false,
      Paint()
        ..color = const Color(0x6600F0FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      arcRect,
      math.pi - 0.4,
      math.pi * 0.28,
      false,
      Paint()
        ..color = const Color(0x4D10E89B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    final sweepRect = Rect.fromCircle(center: Offset.zero, radius: maxR * 0.89);
    canvas.drawCircle(
      Offset.zero,
      maxR * 0.89,
      Paint()
        ..shader = const SweepGradient(
          colors: [Color(0x0000E5FF), Color(0x1600E5FF), Color(0x0000E5FF)],
          stops: [0.0, 0.08, 0.22],
        ).createShader(sweepRect),
    );

    canvas.restore();
  }

  /// Vẽ khối đùn nổi 3D nhiều tầng không dùng MaskFilter.blur để cực nhẹ trên Web GPU.
  void _paint3DExtrusion(
    Canvas canvas,
    Path path, {
    required int layers,
    required double stepX,
    required double stepY,
    bool brightTint = false,
  }) {
    // 2 lớp bóng đổ phẳng trong suốt thay cho Gaussian blur nặng GPU.
    canvas.save();
    canvas.translate(layers * stepX + 5, layers * stepY + 10);
    canvas.drawPath(path, Paint()..color = const Color(0x3600040D));
    canvas.restore();

    canvas.save();
    canvas.translate(layers * stepX + 2.5, layers * stepY + 5);
    canvas.drawPath(path, Paint()..color = const Color(0x66000714));
    canvas.restore();

    for (var i = layers; i >= 1; i--) {
      final t = 1.0 - (i / layers);
      final fill = Color.lerp(
        brightTint ? const Color(0xFF063C5E) : const Color(0xFF04253D),
        brightTint ? const Color(0xFF0F88B0) : const Color(0xFF0A5D80),
        t,
      )!;
      canvas.save();
      canvas.translate(i * stepX, i * stepY);
      canvas.drawPath(path, Paint()..color = fill);
      if (i == layers) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0x7000E5FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
      }
      canvas.restore();
    }
  }

  void _paintOuterNeonContour(
    Canvas canvas,
    Path path, {
    required double intensity,
  }) {
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(
          0xFF00E5FF,
        ).withValues(alpha: (0.18 * intensity).clamp(0, 0.45))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(
          0xFF00E5FF,
        ).withValues(alpha: (0.48 * intensity).clamp(0, 0.85))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(
          0xFF9EFAFF,
        ).withValues(alpha: (0.92 * intensity).clamp(0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintProvincePolygon(
    Canvas canvas,
    Path path, {
    required VietnamProvinceStats stats,
    required int maxActivity,
    required bool dimmed,
  }) {
    final bounds = path.getBounds();
    if (bounds.isEmpty) return;

    final heat = stats.totalActivity <= 0
        ? 0.0
        : (math.log(stats.totalActivity + 1) / math.log(maxActivity + 1)).clamp(
            0.18,
            1.0,
          );

    Color topColor;
    Color bottomColor;
    Color borderColor;
    double borderWidth;

    if (dimmed) {
      topColor = const Color(0xFF061A31);
      bottomColor = const Color(0xFF041122);
      borderColor = ReviewHudColors.cyan.withValues(alpha: 0.20);
      borderWidth = 0.75;
    } else if (stats.hasAlert) {
      topColor = const Color(0xFF1A5A78);
      bottomColor = const Color(0xFF0B2B45);
      borderColor = const Color(0x9965F0FF);
      borderWidth = 1.0;
    } else {
      topColor = Color.lerp(
        const Color(0xFF0A4766),
        const Color(0xFF149BB8),
        heat,
      )!;
      bottomColor = Color.lerp(
        const Color(0xFF052138),
        const Color(0xFF0A526E),
        heat,
      )!;
      borderColor = Color.lerp(
        const Color(0x5C25C4E8),
        const Color(0xAA6BF5FF),
        heat,
      )!;
      borderWidth = heat > 0 ? 1.05 : 0.78;
    }

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ).createShader(bounds),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintSelectedProvinceSurface(Canvas canvas, Path path) {
    final bounds = path.getBounds();
    if (bounds.isEmpty) return;

    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.15, -0.25),
          radius: 0.95,
          colors: const [
            Color(0xFF1EC8E8),
            Color(0xFF0F7C9E),
            Color(0xFF083F5E),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(bounds),
    );

    canvas.save();
    canvas.clipPath(path);
    final innerGrid = Paint()
      ..color = const Color(0x22AEFCFF)
      ..strokeWidth = 0.7;
    const step = 20.0;
    for (var x = bounds.left; x <= bounds.right; x += step) {
      canvas.drawLine(
        Offset(x, bounds.top),
        Offset(x, bounds.bottom),
        innerGrid,
      );
    }
    for (var y = bounds.top; y <= bounds.bottom; y += step) {
      canvas.drawLine(
        Offset(bounds.left, y),
        Offset(bounds.right, y),
        innerGrid,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(
        bounds.left,
        bounds.top,
        bounds.width,
        bounds.height * 0.45,
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x2CFFFFFF), Color(0x00FFFFFF)],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  void _paintArchipelagos(Canvas canvas, {required double alpha}) {
    if (alpha <= 0.02) return;
    for (final arch in vietnamArchipelagos) {
      final anchor = projection.project(arch.lng, arch.lat);
      final clamped = Offset(
        anchor.dx.clamp(68.0, projection.size.width - 62.0),
        anchor.dy.clamp(42.0, projection.size.height - 32.0),
      );

      for (final dot in arch.dots) {
        final pt = projection.project(dot[0], dot[1]);
        final d = Offset(
          clamped.dx + (pt.dx - anchor.dx) * 0.55,
          clamped.dy + (pt.dy - anchor.dy) * 0.55,
        );
        canvas.drawCircle(
          d,
          3.4,
          Paint()..color = ReviewHudColors.cyan.withValues(alpha: 0.25 * alpha),
        );
        canvas.drawCircle(
          d,
          1.4,
          Paint()
            ..color = const Color(0xFF9EFAFF).withValues(alpha: 0.9 * alpha),
        );
      }

      final boxRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: clamped.translate(0, 14),
          width: 82,
          height: 17,
        ),
        const Radius.circular(3),
      );
      canvas.drawRRect(
        boxRect,
        Paint()..color = const Color(0xAA05152C).withValues(alpha: 0.8 * alpha),
      );
      canvas.drawRRect(
        boxRect,
        Paint()
          ..color = ReviewHudColors.cyan.withValues(alpha: 0.35 * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      _drawLabel(
        canvas,
        arch.name,
        clamped.translate(0, 14),
        fontSize: 9,
        color: const Color(0xFF9EDFF8).withValues(alpha: alpha),
        bold: false,
      );
    }
  }

  void _paintNationalBeaconsAndLabels(Canvas canvas, {required double alpha}) {
    if (alpha <= 0.02) return;

    for (final geo in vietnamProvincesGeo) {
      final stats = statsByCode[geo.code]!;
      final isActive = stats.totalActivity > 0;
      if (!isActive && !geo.isMajorHub) continue;

      final pos = projection.project(geo.centerLng, geo.centerLat);
      if (pos.dx < 16 ||
          pos.dx > projection.size.width - 16 ||
          pos.dy < 16 ||
          pos.dy > projection.size.height - 16) {
        continue;
      }

      if (isActive) {
        canvas.drawCircle(
          pos,
          9.5,
          Paint()
            ..color =
                (stats.hasAlert ? ReviewHudColors.red : const Color(0xFFFFC13B))
                    .withValues(alpha: 0.38 * alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      _drawGoldenPin(
        canvas,
        pos,
        scale: isActive ? 1.12 : 0.78,
        alert: stats.hasAlert,
        alpha: alpha,
      );

      final showLabel =
          isActive ||
          (isWide &&
              const {
                '01',
                '31',
                '22',
                '40',
                '46',
                '48',
                '56',
                '66',
                '79',
                '92',
                '96',
                '15',
                '11',
                '04',
              }.contains(geo.code));

      if (showLabel) {
        final labelText = isActive
            ? '${geo.name} (${stats.totalActivity})'
            : geo.name;
        _drawLabel(
          canvas,
          labelText,
          pos.translate(0, 10.5),
          fontSize: isActive ? 10.2 : 9.0,
          color: isActive
              ? const Color(0xFFFFE598).withValues(alpha: alpha)
              : const Color(0xFFD6F1FF).withValues(alpha: 0.85 * alpha),
          bold: isActive,
        );
      }
    }
  }

  void _paintFocusedProvincePoints(
    Canvas canvas,
    VietnamProvinceStats stats, {
    required double alpha,
  }) {
    if (alpha <= 0.02) return;
    final pts = stats.pointsOf(layerFilter);

    final centerPos = projection.project(
      stats.geo.centerLng,
      stats.geo.centerLat,
    );
    _drawLabel(
      canvas,
      stats.geo.name.toUpperCase(),
      centerPos.translate(0, -14),
      fontSize: 12.5,
      color: Colors.white.withValues(alpha: 0.92 * alpha),
      bold: true,
    );

    if (pts.isEmpty) {
      _drawGoldenPin(canvas, centerPos, scale: 1.2, alert: false, alpha: alpha);
      return;
    }

    final viewport = (Offset.zero & projection.size).inflate(16);
    for (final pt in pts) {
      final pos = projection.project(pt.lng, pt.lat);
      if (!viewport.contains(pos)) continue;
      final color = _pointColor(pt);
      final isSelected = pt == selectedPoint;

      canvas.drawCircle(
        pos,
        isSelected ? 14.0 : (pt.flag ? 10.0 : 7.5),
        Paint()
          ..color = color.withValues(alpha: (isSelected ? 0.38 : 0.24) * alpha),
      );

      canvas.drawCircle(
        pos,
        isSelected ? 5.6 : (pt.flag ? 4.4 : 3.6),
        Paint()..color = color.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        pos,
        isSelected ? 5.6 : (pt.flag ? 4.4 : 3.6),
        Paint()
          ..color = (isSelected ? Colors.white : const Color(0xFF041122))
              .withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.0 : 1.1,
      );

      if (isSelected) {
        canvas.drawCircle(
          pos,
          11.5,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85 * alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  void _paintNeighborLabels(
    Canvas canvas,
    String selectedCode, {
    required double alpha,
  }) {
    if (alpha <= 0.05) return;
    for (final geo in vietnamProvincesGeo) {
      if (geo.code == selectedCode) continue;
      final pos = projection.project(geo.centerLng, geo.centerLat);
      if (pos.dx < 36 ||
          pos.dx > projection.size.width - 36 ||
          pos.dy < 36 ||
          pos.dy > projection.size.height - 36) {
        continue;
      }
      _drawLabel(
        canvas,
        geo.name,
        pos,
        fontSize: 9.2,
        color: const Color(0xFF6B98B8).withValues(alpha: 0.72 * alpha),
        bold: false,
      );
    }
  }

  void _drawGoldenPin(
    Canvas canvas,
    Offset base, {
    required double scale,
    required bool alert,
    required double alpha,
  }) {
    final r = 4.6 * scale;
    final h = 11.5 * scale;
    final head = Offset(base.dx, base.dy - h);

    canvas.drawOval(
      Rect.fromCenter(center: base, width: r * 2.2, height: r * 0.85),
      Paint()
        ..color = (alert ? ReviewHudColors.red : const Color(0xFFFFC94A))
            .withValues(alpha: 0.42 * alpha),
    );

    final pin = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        base.dx - r * 1.15,
        head.dy + r * 0.8,
        head.dx - r,
        head.dy,
      )
      ..arcToPoint(Offset(head.dx + r, head.dy), radius: Radius.circular(r))
      ..quadraticBezierTo(
        base.dx + r * 1.15,
        head.dy + r * 0.8,
        base.dx,
        base.dy,
      )
      ..close();

    final pinRect = Rect.fromLTRB(
      head.dx - r,
      head.dy - r,
      head.dx + r,
      base.dy,
    );
    canvas.drawPath(
      pin,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: alert
              ? [
                  const Color(0xFFFF9A7B).withValues(alpha: alpha),
                  ReviewHudColors.red.withValues(alpha: alpha),
                ]
              : [
                  const Color(0xFFFFF0A6).withValues(alpha: alpha),
                  const Color(0xFFFFAD1F).withValues(alpha: alpha),
                  const Color(0xFFD96B00).withValues(alpha: alpha),
                ],
        ).createShader(pinRect),
    );

    canvas.drawCircle(
      head.translate(-r * 0.25, -r * 0.15),
      r * 0.32,
      Paint()..color = Colors.white.withValues(alpha: 0.85 * alpha),
    );
  }

  /// Vẽ nhãn gọn nhẹ (dùng nền bóng 1px sắc nét, không dùng blurRadius gây nghẽn glyph atlas trên Web).
  void _drawLabel(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required Color color,
    required bool bold,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: color,
          letterSpacing: 0.2,
          shadows: const [
            Shadow(color: Color(0xF0020814), offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
    tp.dispose();
  }

  static Color _pointColor(AdminTwinPoint point) => switch (point.kind) {
    AdminTwinPointKind.order =>
      point.flag ? ReviewHudColors.red : ReviewHudColors.cyan,
    AdminTwinPointKind.driver =>
      point.flag ? ReviewHudColors.amber : ReviewHudColors.emerald,
    AdminTwinPointKind.ticket =>
      point.flag ? ReviewHudColors.red : ReviewHudColors.violet,
  };

  @override
  bool shouldRepaint(covariant Vietnam3DMapPainter old) =>
      old.isolateProvince != isolateProvince ||
      (old.neighborAlpha - neighborAlpha).abs() > 1e-4 ||
      (old.focusProgress - focusProgress).abs() > 1e-4 ||
      (isolateProvince && neighborAlpha <= 0.01
          ? old.statsByCode[selectedCode] != statsByCode[selectedCode]
          : old.statsByCode != statsByCode) ||
      old.selectedCode != selectedCode ||
      old.layerFilter != layerFilter ||
      old.selectedPoint != selectedPoint ||
      old.isWide != isWide ||
      !old.projection.sameCameraAs(projection);
}
