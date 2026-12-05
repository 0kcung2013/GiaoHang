import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'review_hud_theme.dart';
import 'review_twin_scene.dart';

/// Vẽ sân khấu Hologram 3D: sàn radar đồng tâm + tia quét + đường năng lượng +
/// đảo lục giác phát sáng + tinh thể pha lê 3D lơ lửng + thẻ nhãn HUD không đè hình.
class ReviewTwinPainter extends CustomPainter {
  ReviewTwinPainter({
    required this.projector,
    required this.items,
    required this.links,
    required this.extent,
    this.hoveredId,
    this.selectedId,
  });

  final TwinProjector projector;
  final List<TwinProjectedNode> items;
  final List<TwinLink> links;
  final double extent;
  final String? hoveredId;
  final String? selectedId;

  @override
  void paint(Canvas canvas, Size size) {
    _backdrop(canvas, size);
    _radarFloor(canvas);
    _energyLinks(canvas);
    for (final item in items) {
      _drawNode(canvas, item);
    }
    // Vẽ thẻ nhãn HUD sau cùng để luôn sắc nét, không bị tinh thể che.
    for (final item in items) {
      _drawCallout(canvas, item);
    }
  }

  void _backdrop(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.05),
          radius: 0.82,
          colors: [Color(0xFF0A2447), ReviewHudColors.mapBg],
        ).createShader(Offset.zero & size),
    );
  }

  void _radarFloor(Canvas canvas) {
    final maxR = extent * 0.96;

    // Đĩa nền radar 3D tối sâu
    final outer = _circlePath(0, 0, 0, maxR, 72);
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.12),
          radius: 0.6,
          colors: [Color(0xFF0A2142), Color(0xFF041024)],
        ).createShader(outer.getBounds()),
    );

    // Tia quét radar bán trong suốt dạng quạt hologram
    final sweep = Path()
      ..moveTo(projector.project(0, 0, 0).dx, projector.project(0, 0, 0).dy);
    const startAngle = -0.85;
    const sweepSpan = 0.65;
    for (var i = 0; i <= 18; i++) {
      final a = startAngle + sweepSpan * (i / 18);
      final pt = projector.project(math.cos(a) * maxR, 0, math.sin(a) * maxR);
      sweep.lineTo(pt.dx, pt.dy);
    }
    sweep.close();
    canvas.drawPath(sweep, Paint()..color = const Color(0x1600E5FF));
    final leadEnd = projector.project(
      math.cos(startAngle + sweepSpan) * maxR,
      0,
      math.sin(startAngle + sweepSpan) * maxR,
    );
    canvas.drawLine(
      projector.project(0, 0, 0),
      leadEnd,
      Paint()
        ..color = const Color(0x6600E5FF)
        ..strokeWidth = 1.3,
    );

    // Các vòng đồng tâm
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (final (factor, alpha) in const [
      (0.32, 0.22),
      (0.64, 0.28),
      (0.96, 0.48),
      (1.02, 0.16),
    ]) {
      ringPaint.color = ReviewHudColors.cyan.withValues(alpha: alpha);
      canvas.drawPath(_circlePath(0, 0, 0, extent * factor, 72), ringPaint);
    }

    // Các tia chia góc 30°
    final spokePaint = Paint()
      ..color = const Color(0x1F00D4FF)
      ..strokeWidth = 0.75;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      canvas.drawLine(
        projector.project(
          math.cos(a) * maxR * 0.2,
          0,
          math.sin(a) * maxR * 0.2,
        ),
        projector.project(math.cos(a) * maxR, 0, math.sin(a) * maxR),
        spokePaint,
      );
    }

    // Vạch chia độ la bàn trên vòng ngoài
    final tickPaint = Paint()
      ..color = const Color(0x5500E5FF)
      ..strokeWidth = 1.0;
    for (var i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      final inner = i % 3 == 0 ? maxR * 0.93 : maxR * 0.96;
      canvas.drawLine(
        projector.project(math.cos(a) * inner, 0, math.sin(a) * inner),
        projector.project(math.cos(a) * maxR, 0, math.sin(a) * maxR),
        tickPaint,
      );
    }
  }

  void _energyLinks(Canvas canvas) {
    for (final link in links) {
      final p1 = projector.project(link.fromX, link.y, link.fromZ);
      final p2 = projector.project(link.toX, link.y, link.toZ);

      // Hào quang tia năng lượng
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = link.color.withValues(alpha: 0.26)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      // Lõi tia mảnh sắc nét
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = link.color.withValues(alpha: 0.75)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
      // Hạt năng lượng dọc đường truyền
      for (final t in const [0.35, 0.65]) {
        final dot = Offset.lerp(p1, p2, t)!;
        canvas.drawCircle(dot, 2.6, Paint()..color = Colors.white);
        canvas.drawCircle(
          dot,
          5.5,
          Paint()..color = link.color.withValues(alpha: 0.35),
        );
      }
    }
  }

  void _drawNode(Canvas canvas, TwinProjectedNode item) {
    final node = item.node;
    final hovered = node.id == hoveredId;
    final selected = node.id == selectedId;

    switch (node.kind) {
      case TwinNodeKind.cluster:
        _drawHexPedestal(
          canvas,
          node.x,
          0,
          node.z,
          node.radius,
          0.11,
          node.color,
          highlighted: false,
        );
      case TwinNodeKind.core:
        _drawHexPedestal(
          canvas,
          node.x,
          0,
          node.z,
          node.radius,
          0.12,
          node.color,
          highlighted: false,
        );
        _drawBeam(canvas, node.x, 0.12, node.elevation, node.z, node.color);
        if (node.starCount > 0) {
          _drawStarCluster(canvas, item, hovered: false, selected: false);
        } else {
          _drawCrystal(canvas, node, hovered: false, selected: false);
        }
      case TwinNodeKind.beacon:
        _drawHexPedestal(
          canvas,
          node.x,
          0,
          node.z,
          node.radius,
          0.16,
          node.color,
          highlighted: hovered || selected,
        );
        _drawHaloSegments(canvas, node, hovered: hovered);
        _drawBeam(canvas, node.x, 0.16, node.elevation, node.z, node.color);
        _drawStarCluster(canvas, item, hovered: hovered, selected: selected);
        if (node.orbitDots > 0) _drawOrbitSatellites(canvas, node);
      case TwinNodeKind.gem:
        // Đế nhỏ phát sáng trên đảo lý do + tia laser nâng icon sao 3D
        canvas.drawPath(
          _circlePath(node.x, node.y + 0.02, node.z, node.radius * 0.72, 20),
          Paint()..color = node.color.withValues(alpha: 0.28),
        );
        canvas.drawPath(
          _circlePath(node.x, node.y + 0.02, node.z, node.radius * 0.72, 20),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = node.color.withValues(alpha: 0.78),
        );
        _drawBeam(
          canvas,
          node.x,
          node.y + 0.02,
          node.y + node.elevation,
          node.z,
          node.color,
        );
        _drawStarCluster(canvas, item, hovered: hovered, selected: selected);
        if (selected) _drawTargetReticle(canvas, item);
    }
  }

  void _drawHexPedestal(
    Canvas canvas,
    double cx,
    double y0,
    double cz,
    double r,
    double h,
    Color tone, {
    required bool highlighted,
  }) {
    final topPts = <Offset>[];
    final botPts = <Offset>[];
    final dirs = <(double, double)>[];
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 6 + i * math.pi / 3;
      final dx = math.cos(a) * r;
      final dz = math.sin(a) * r;
      dirs.add((dx, dz));
      botPts.add(projector.project(cx + dx, y0, cz + dz));
      topPts.add(projector.project(cx + dx, y0 + h, cz + dz));
    }

    // Bóng tỏa mềm trên mặt radar
    final shadow = Path()..addPolygon(botPts, true);
    canvas.drawPath(
      shadow,
      Paint()
        ..color = tone.withValues(alpha: highlighted ? 0.34 : 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Các mặt bên lục giác hướng về người xem
    for (var i = 0; i < 6; i++) {
      final next = (i + 1) % 6;
      final nx = (dirs[i].$1 + dirs[next].$1) / 2;
      final nz = (dirs[i].$2 + dirs[next].$2) / 2;
      if (projector.faceDepth(nx, nz) <= 0) continue;
      final shade = ((projector.faceScreenX(nx, nz) / r) + 1) / 2;
      final face = Path()
        ..addPolygon([botPts[i], botPts[next], topPts[next], topPts[i]], true);
      canvas.drawPath(
        face,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF0A2040),
            tone,
            0.16 + 0.14 * shade,
          )!,
      );
      canvas.drawPath(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = tone.withValues(alpha: highlighted ? 0.85 : 0.45),
      );
    }

    // Mặt trên lục giác kính mờ
    final top = Path()..addPolygon(topPts, true);
    canvas.drawPath(
      top,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF0B2245),
          tone,
          highlighted ? 0.24 : 0.12,
        )!,
    );
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? 1.8 : 1.15
        ..color = tone.withValues(alpha: highlighted ? 0.95 : 0.62),
    );

    // Lục giác con bên trong tạo chi tiết cơ khí HUD
    final innerPts = [
      for (final (dx, dz) in dirs)
        projector.project(cx + dx * 0.62, y0 + h + 0.01, cz + dz * 0.62),
    ];
    canvas.drawPath(
      Path()..addPolygon(innerPts, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = tone.withValues(alpha: 0.35),
    );
  }

  void _drawHaloSegments(
    Canvas canvas,
    TwinNode node, {
    required bool hovered,
  }) {
    final ringR = node.radius * 1.16;
    const ringY = 0.22;

    // Vòng nền mờ
    canvas.drawPath(
      _circlePath(node.x, ringY, node.z, ringR, 42),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hovered ? 3.5 : 2.6
        ..color = node.color.withValues(alpha: 0.18),
    );

    if (node.segments.isEmpty) return;

    var start = -math.pi / 2;
    for (final seg in node.segments) {
      final span = math.max(0.18, seg.fraction * 2 * math.pi - 0.08);
      final arc = _arcPath(node.x, ringY, node.z, ringR, start, span, 28);
      canvas.drawPath(
        arc,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hovered ? 6.5 : 5.0
          ..strokeCap = StrokeCap.round
          ..color = seg.color.withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        arc,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hovered ? 4.0 : 3.2
          ..strokeCap = StrokeCap.round
          ..color = seg.color,
      );
      start += seg.fraction * 2 * math.pi;
    }
  }

  void _drawBeam(
    Canvas canvas,
    double x,
    double y0,
    double y1,
    double z,
    Color color,
  ) {
    final bottom = projector.project(x, y0, z);
    final top = projector.project(x, y1, z);
    canvas.drawLine(
      bottom,
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            color.withValues(alpha: 0.55),
            color.withValues(alpha: 0.08),
          ],
        ).createShader(Rect.fromPoints(bottom, top))
        ..strokeWidth = 2.0,
    );
  }

  void _drawCrystal(
    Canvas canvas,
    TwinNode node, {
    required bool hovered,
    required bool selected,
  }) {
    final r = node.crystalRadius * (hovered ? 1.09 : 1.0);
    final halfH = node.crystalHeight * (hovered ? 1.09 : 1.0) / 2;
    if (r <= 0.01 || halfH <= 0.01) return;

    final cy = node.y + node.elevation;
    final topApex = projector.project(node.x, cy + halfH, node.z);
    final botApex = projector.project(node.x, cy - halfH, node.z);
    final center = projector.project(node.x, cy, node.z);

    // Hào quang phát sáng phía sau tinh thể
    if (!node.hollow || hovered || selected) {
      canvas.drawCircle(
        center,
        r * projector.scaleAt(node.x, node.z) * (hovered ? 1.7 : 1.35),
        Paint()
          ..color = node.color.withValues(
            alpha: selected
                ? 0.42
                : hovered
                ? 0.34
                : 0.22,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    // 6 đỉnh xích đạo tạo tinh thể pha lê 12 mặt (hexagonal bipyramid)
    const sides = 6;
    final eq3d = <(double, double)>[];
    final eq2d = <Offset>[];
    for (var i = 0; i < sides; i++) {
      final a = math.pi / 6 + i * (2 * math.pi / sides);
      final dx = math.cos(a) * r;
      final dz = math.sin(a) * r;
      eq3d.add((dx, dz));
      eq2d.add(projector.project(node.x + dx, cy, node.z + dz));
    }

    // Vẽ các mặt dưới trước, mặt trên sau (chỉ mặt hướng về camera nếu đặc)
    for (final isUpper in const [false, true]) {
      final apex = isUpper ? topApex : botApex;
      for (var i = 0; i < sides; i++) {
        final next = (i + 1) % sides;
        final nx = (eq3d[i].$1 + eq3d[next].$1) / 2;
        final nz = (eq3d[i].$2 + eq3d[next].$2) / 2;
        final facing = projector.faceDepth(nx, nz);

        final tri = Path()..addPolygon([apex, eq2d[i], eq2d[next]], true);
        if (node.hollow) {
          canvas.drawPath(
            tri,
            Paint()
              ..color = node.color.withValues(alpha: isUpper ? 0.08 : 0.04),
          );
          canvas.drawPath(
            tri,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = facing > 0 ? 1.15 : 0.6
              ..color = node.color.withValues(alpha: facing > 0 ? 0.65 : 0.24),
          );
        } else if (facing >= -0.02) {
          final light = ((projector.faceScreenX(nx, nz) / r) + 1) / 2;
          final fill = isUpper
              ? Color.lerp(node.color, Colors.white, 0.14 + 0.36 * light)!
              : Color.lerp(
                  node.color,
                  const Color(0xFF041024),
                  0.28 + 0.32 * (1 - light),
                )!;
          canvas.drawPath(
            tri,
            Paint()..color = fill.withValues(alpha: hovered ? 0.96 : 0.88),
          );
          canvas.drawPath(
            tri,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = selected ? 1.5 : 1.0
              ..color = Color.lerp(
                node.color,
                Colors.white,
                0.65,
              )!.withValues(alpha: 0.78),
          );
        }
      }
    }

    // Tâm lõi sáng bên trong tinh thể
    if (!node.hollow) {
      canvas.drawCircle(
        center,
        math.max(2.5, r * projector.scaleAt(node.x, node.z) * 0.22),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // Vòng năng lượng cảnh báo cho hồ sơ chưa nhận / kháng cáo
    if (node.pulse) {
      canvas.drawPath(
        _circlePath(node.x, cy, node.z, r * 1.48, 32),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = node.color.withValues(alpha: 0.55),
      );
    }
  }

  /// Vẽ đúng 1, 2 hoặc 3 ngôi sao 5 cánh 3D nổi có vát cạnh phát sáng.
  void _drawStarCluster(
    Canvas canvas,
    TwinProjectedNode item, {
    required bool hovered,
    required bool selected,
  }) {
    final node = item.node;
    final count = node.starCount.clamp(1, 3);
    final baseR = node.crystalRadius * item.localScale * (hovered ? 1.1 : 1.0);
    if (baseR < 2) return;
    final c = item.crystalCenter;

    // Hào quang phía sau cụm sao
    if (!node.hollow || hovered || selected) {
      canvas.drawCircle(
        c,
        baseR * (count == 1 ? 1.65 : 1.95),
        Paint()
          ..color = node.color.withValues(
            alpha: selected
                ? 0.42
                : hovered
                ? 0.34
                : 0.22,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    // Bố cục cân đối theo đúng số sao:
    // 1★: 1 sao lớn chính giữa
    // 2★: 2 sao đối xứng ngang
    // 3★: 3 sao kiểu vương miện (1 sao giữa cao hơn + 2 sao hai bên)
    final layout = switch (count) {
      1 => [(Offset.zero, baseR * 1.12)],
      2 => [
        (Offset(-baseR * 0.72, baseR * 0.06), baseR * 0.78),
        (Offset(baseR * 0.72, -baseR * 0.04), baseR * 0.78),
      ],
      _ => [
        (Offset(-baseR * 0.86, baseR * 0.22), baseR * 0.66),
        (Offset(baseR * 0.86, baseR * 0.22), baseR * 0.66),
        (Offset(0, -baseR * 0.34), baseR * 0.78),
      ],
    };

    for (final (offset, r) in layout) {
      _draw3dStarIcon(
        canvas,
        c + offset,
        r,
        node.color,
        hollow: node.hollow,
        hovered: hovered,
        selected: selected,
      );
    }

    if (node.pulse) {
      canvas.drawPath(
        _circlePath(
          node.x,
          node.y + node.elevation,
          node.z,
          node.crystalRadius * 1.55,
          32,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = node.color.withValues(alpha: 0.55),
      );
    }
  }

  /// Một ngôi sao 5 cánh 3D vát 10 mặt (beveled crystal star) có độ dày phía sau.
  void _draw3dStarIcon(
    Canvas canvas,
    Offset center,
    double outerR,
    Color color, {
    required bool hollow,
    required bool hovered,
    required bool selected,
  }) {
    final innerR = outerR * 0.44;
    final backShift = Offset(outerR * 0.14, outerR * 0.18);
    final pts = <Offset>[];
    final backPts = <Offset>[];
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * (math.pi / 5);
      final rad = i.isEven ? outerR : innerR;
      final p = Offset(
        center.dx + math.cos(a) * rad,
        center.dy + math.sin(a) * rad,
      );
      pts.add(p);
      backPts.add(p + backShift);
    }

    final frontOutline = Path()..addPolygon(pts, true);

    if (hollow) {
      // Trạng thái 0 hồ sơ: ngôi sao wireframe hologram mảnh, vẫn thấy rõ hình sao
      canvas.drawPath(
        Path()..addPolygon(backPts, true),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = color.withValues(alpha: 0.25),
      );
      canvas.drawPath(
        frontOutline,
        Paint()..color = color.withValues(alpha: hovered ? 0.18 : 0.09),
      );
      for (var i = 0; i < 10; i++) {
        canvas.drawLine(
          center,
          pts[i],
          Paint()
            ..color = color.withValues(alpha: 0.32)
            ..strokeWidth = 0.75,
        );
      }
      canvas.drawPath(
        frontOutline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = hovered ? 1.8 : 1.35
          ..color = color.withValues(alpha: hovered ? 0.95 : 0.72),
      );
      return;
    }

    // Mặt hông tạo độ dày 3D cho ngôi sao
    canvas.drawPath(
      Path()..addPolygon(backPts, true),
      Paint()..color = Color.lerp(color, const Color(0xFF040D1E), 0.62)!,
    );
    for (var i = 0; i < 10; i++) {
      final next = (i + 1) % 10;
      final rim = Path()
        ..addPolygon([pts[i], pts[next], backPts[next], backPts[i]], true);
      canvas.drawPath(
        rim,
        Paint()..color = Color.lerp(color, const Color(0xFF040D1E), 0.48)!,
      );
    }

    // 10 mặt vát hướng về đỉnh tâm (5 cánh sáng–tối xen kẽ tạo khối 3D nổi)
    final apex = center - Offset(outerR * 0.04, outerR * 0.05);
    for (var i = 0; i < 10; i++) {
      final next = (i + 1) % 10;
      final facet = Path()..addPolygon([apex, pts[i], pts[next]], true);
      final isLightSide = i.isEven;
      final topBoost = (i <= 2 || i >= 8) ? 0.14 : 0.0;
      final fill = isLightSide
          ? Color.lerp(color, Colors.white, (0.22 + topBoost).clamp(0, 0.55))!
          : Color.lerp(color, const Color(0xFF06152B), 0.28 - topBoost * 0.5)!;
      canvas.drawPath(
        facet,
        Paint()..color = fill.withValues(alpha: hovered ? 0.98 : 0.92),
      );
    }

    // Viền sáng sắc nét quanh cánh sao + tâm phát sáng
    canvas.drawPath(
      frontOutline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = selected ? 1.8 : 1.15
        ..color = Color.lerp(
          color,
          Colors.white,
          0.65,
        )!.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      apex,
      math.max(2.0, outerR * 0.16),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.82)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  void _drawOrbitSatellites(Canvas canvas, TwinNode node) {
    final cy = node.y + node.elevation;
    final orbitR = node.crystalRadius * 1.65;
    for (var i = 0; i < node.orbitDots; i++) {
      final a = i * (2 * math.pi / node.orbitDots) + 0.4;
      final pt = projector.project(
        node.x + math.cos(a) * orbitR,
        cy + math.sin(a * 2) * 0.14,
        node.z + math.sin(a) * orbitR,
      );
      canvas.drawCircle(
        pt,
        5,
        Paint()..color = node.color.withValues(alpha: 0.32),
      );
      canvas.drawCircle(pt, 2.4, Paint()..color = Colors.white);
    }
  }

  void _drawTargetReticle(Canvas canvas, TwinProjectedNode item) {
    final c = item.crystalCenter;
    final r = item.hitRadius * 0.78;
    final paint = Paint()
      ..color = ReviewHudColors.cyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    for (var i = 0; i < 4; i++) {
      final start = i * math.pi / 2 + 0.22;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        math.pi / 2 - 0.44,
        false,
        paint,
      );
    }
  }

  void _drawCallout(Canvas canvas, TwinProjectedNode item) {
    final node = item.node;
    if (node.title == null && node.badge == null) return;

    if (node.kind == TwinNodeKind.cluster) {
      final pos = projector.project(node.x, 0.1, node.z + node.radius + 0.32);
      _drawHudPill(
        canvas,
        pos,
        badge: null,
        title: node.title!,
        subtitle: null,
        accent: ReviewHudColors.cyan,
        compact: true,
      );
      return;
    }

    if (node.kind == TwinNodeKind.gem) {
      final pos = projector.project(
        node.x,
        node.y + node.elevation + node.crystalHeight * 0.65 + 0.22,
        node.z,
      );
      _drawHudPill(
        canvas,
        pos,
        badge: null,
        title: node.title!,
        subtitle: null,
        accent: node.color,
        compact: true,
      );
      return;
    }

    if (node.kind == TwinNodeKind.core) {
      // Đặt nhãn lõi ngay phía dưới bệ lõi để không bao giờ đè lên ngôi sao 2★ phía trên.
      final pos = projector.project(node.x, 0.05, node.z + node.radius + 0.36);
      _drawHudPill(
        canvas,
        pos,
        badge: node.badge,
        title: node.title ?? '',
        subtitle: node.subtitle,
        accent: node.color,
        compact: true,
      );
      return;
    }

    final anchorY = node.y + node.elevation + node.crystalHeight * 0.62 + 0.38;
    final pos = projector.project(node.x, anchorY, node.z);
    _drawHudPill(
      canvas,
      pos,
      badge: node.badge,
      title: node.title ?? '',
      subtitle: node.subtitle,
      accent: node.color,
      compact: false,
      highlighted: node.id == hoveredId || node.id == selectedId,
    );
  }

  void _drawHudPill(
    Canvas canvas,
    Offset center, {
    required String? badge,
    required String title,
    required String? subtitle,
    required Color accent,
    bool compact = false,
    bool highlighted = false,
  }) {
    final mainText = TextPainter(
      text: TextSpan(
        children: [
          if (badge != null)
            TextSpan(
              text: '$badge  ',
              style: TextStyle(
                fontSize: compact ? 11.5 : 13.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          TextSpan(
            text: title,
            style: TextStyle(
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w700,
              color: ReviewHudColors.text,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    TextPainter? subText;
    if (subtitle != null && subtitle.isNotEmpty) {
      subText = TextPainter(
        text: TextSpan(
          text: subtitle,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: ReviewHudColors.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }

    final w =
        math.max(mainText.width, subText?.width ?? 0) + (compact ? 14 : 18);
    final h =
        mainText.height +
        (subText == null ? 0 : subText.height + 2) +
        (compact ? 8 : 10);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: w, height: h),
      const Radius.circular(5),
    );

    canvas.drawRRect(rect, Paint()..color = const Color(0xE6040F22));
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? 1.5 : 1.0
        ..color = accent.withValues(alpha: highlighted ? 0.95 : 0.55),
    );

    final topY = rect.top + (compact ? 4 : 5);
    mainText.paint(canvas, Offset(center.dx - mainText.width / 2, topY));
    if (subText != null) {
      subText.paint(
        canvas,
        Offset(center.dx - subText.width / 2, topY + mainText.height + 2),
      );
    }
  }

  Path _circlePath(double cx, double y, double cz, double r, int steps) {
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final a = (2 * math.pi * i) / steps;
      final pt = projector.project(
        cx + math.cos(a) * r,
        y,
        cz + math.sin(a) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path..close();
  }

  Path _arcPath(
    double cx,
    double y,
    double cz,
    double r,
    double start,
    double span,
    int steps,
  ) {
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final a = start + span * (i / steps);
      final pt = projector.project(
        cx + math.cos(a) * r,
        y,
        cz + math.sin(a) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant ReviewTwinPainter old) => true;
}
