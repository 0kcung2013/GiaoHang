import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/widgets/iso_draw.dart';
import '../../../support_reviews/twin/review_hud_theme.dart';
import 'admin_twin_nodes.dart';

/// Hình học sân khấu Digital Twin: 6 phân hệ xếp thành vòng quỹ đạo cân đối quanh lõi điều hành.
class AdminTwinStageLayout {
  const AdminTwinStageLayout(this.size);
  final Size size;

  static const padRx = 40.0, padRy = 20.0;
  static const cardHeight = 136.0, rowGap = 148.0, edge = 14.0, top = 26.0;
  static const height = top + rowGap * 3 + 12;

  double get cardWidth => (size.width * 0.255).clamp(192.0, 292.0);
  Offset get core => Offset(size.width / 2, top + rowGap * 1.5);

  double rowCenter(int row) => top + rowGap / 2 + row * rowGap;

  double cardLeft(AdminTwinNode node) =>
      node.onLeft ? edge : size.width - edge - cardWidth;
  double cardTop(AdminTwinNode node) => rowCenter(node.row) - cardHeight / 2;

  /// Mốc neo trên cạnh trong của thẻ phân hệ để nối đường mạch tới bệ 3D.
  Offset cardAnchor(AdminTwinNode node) => Offset(
    node.onLeft ? edge + cardWidth : size.width - edge - cardWidth,
    rowCenter(node.row),
  );

  /// Bệ 3D xếp cong nhẹ quanh lõi trung tâm giúp giảm khoảng trống chết trên màn rộng.
  Offset platform(AdminTwinNode node) {
    final innerEdge = edge + cardWidth + 18 + padRx;
    final halfSpan = math.max(0.0, core.dx - innerEdge - 92);
    final orbitalPull = node.row == 1 ? halfSpan * 0.34 : halfSpan * 0.56;
    final x = innerEdge + orbitalPull;
    return Offset(node.onLeft ? x : size.width - x, rowCenter(node.row) + 10);
  }

  /// Đường mạch gấp góc 45° nối từ lõi trung tâm tới bệ phân hệ.
  List<Offset> conduitPoints(AdminTwinNode node) {
    final start = core;
    final end = platform(node).translate(0, 6);
    if (node.row == 1) {
      return [start, end];
    }
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final bevel = math.min(dx.abs() * 0.36, dy.abs() * 0.85);
    final kneeX = start.dx + dx * 0.52;
    return [
      start,
      Offset(kneeX - dx.sign * bevel * 0.45, start.dy),
      Offset(kneeX + dx.sign * bevel * 0.45, end.dy),
      end,
    ];
  }
}

class AdminTwinVisual {
  const AdminTwinVisual({required this.color, required this.alert});
  final Color color;
  final int alert;

  @override
  bool operator ==(Object other) =>
      other is AdminTwinVisual && color == other.color && alert == other.alert;

  @override
  int get hashCode => Object.hash(color, alert);
}

/// Lớp vẽ TĨNH của sân khấu Digital Twin: chỉ vẽ lại khi dữ liệu hoặc hover đổi.
/// Tách hẳn khỏi lớp nhịp động để giảm >95% chi phí dựng khung trên Flutter Web.
class AdminTwinStageStaticPainter extends CustomPainter {
  const AdminTwinStageStaticPainter({
    required this.visuals,
    required this.selected,
    required this.hovered,
    required this.health,
    required this.coreColor,
  });

  final Map<AdminTwinNode, AdminTwinVisual> visuals;
  final AdminTwinNode? selected, hovered;
  final double health;
  final Color coreColor;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = AdminTwinStageLayout(size);
    _backdropAndGrid(canvas, size, layout);
    _radarRings(canvas, layout.core);
    for (final node in AdminTwinNode.values) {
      _conduit(canvas, layout, node);
    }
    for (final node in AdminTwinNode.values) {
      _node(canvas, layout, node);
    }
    _coreStatic(canvas, layout.core);
  }

  void _backdropAndGrid(
    Canvas canvas,
    Size size,
    AdminTwinStageLayout layout,
  ) {
    final center = layout.core;
    final ambient = Rect.fromCenter(
      center: center,
      width: size.width * 0.68,
      height: size.height * 0.96,
    );
    canvas.drawOval(
      ambient,
      Paint()
        ..shader = RadialGradient(
          colors: [
            coreColor.withValues(alpha: 0.14),
            const Color(0x0D00B8FF),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(ambient),
    );

    // Lưới tọa độ tinh tế tập trung vùng sân khấu trung tâm.
    final gridRect = Rect.fromLTRB(
      layout.cardWidth + AdminTwinStageLayout.edge,
      0,
      size.width - layout.cardWidth - AdminTwinStageLayout.edge,
      size.height,
    );
    if (gridRect.width <= 40) return;

    canvas.save();
    canvas.clipRect(gridRect);
    final gridPaint = Paint()
      ..color = const Color(0x1000D4FF)
      ..strokeWidth = 0.8;
    const step = 44.0;
    for (var x = gridRect.left; x < gridRect.right; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(
        Offset(gridRect.left, y),
        Offset(gridRect.right, y),
        gridPaint,
      );
    }
    canvas.restore();
  }

  void _radarRings(Canvas canvas, Offset center) {
    final outerR = 136.0;
    final midR = 92.0;

    // Vòng radar ngoài dạng chấm đứt.
    final tickPaint = Paint()
      ..color = ReviewHudColors.cyan.withValues(alpha: 0.16)
      ..strokeWidth = 1.1;
    for (var i = 0; i < 36; i++) {
      final a = (i / 36) * math.pi * 2;
      final inner = i % 3 == 0 ? outerR - 7 : outerR - 3;
      canvas.drawLine(
        Offset(center.dx + math.cos(a) * inner, center.dy + math.sin(a) * inner),
        Offset(center.dx + math.cos(a) * outerR, center.dy + math.sin(a) * outerR),
        tickPaint,
      );
    }

    canvas.drawCircle(
      center,
      midR,
      Paint()
        ..color = coreColor.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Trục định vị ngang/dọc mờ.
    final axisPaint = Paint()
      ..color = const Color(0x1400E5FF)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(center.dx - outerR - 14, center.dy),
      Offset(center.dx + outerR + 14, center.dy),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - outerR - 8),
      Offset(center.dx, center.dy + outerR + 8),
      axisPaint,
    );
  }

  void _conduit(
    Canvas canvas,
    AdminTwinStageLayout layout,
    AdminTwinNode node,
  ) {
    final visual = visuals[node]!;
    final active = selected == node || hovered == node;
    final color = visual.alert > 0 ? visual.color : node.color;

    // 1) Đoạn nối ngắn từ thẻ sang bệ 3D.
    final cardPin = layout.cardAnchor(node);
    final padEdge = layout
        .platform(node)
        .translate(
          node.onLeft
              ? -AdminTwinStageLayout.padRx
              : AdminTwinStageLayout.padRx,
          2,
        );
    canvas.drawLine(
      cardPin,
      padEdge,
      Paint()
        ..color = color.withValues(alpha: active ? 0.85 : 0.32)
        ..strokeWidth = active ? 1.8 : 1.1,
    );
    canvas.drawCircle(
      cardPin,
      active ? 3.2 : 2.3,
      Paint()..color = color.withValues(alpha: active ? 1 : 0.7),
    );

    // 2) Tuyến cáp quang từ lõi tới bệ 3D.
    final points = layout.conduitPoints(node);
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x99020916)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 7.0 : 4.8
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    if (active || visual.alert > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: active ? 0.28 : 0.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = active ? 9.5 : 6.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: active ? 0.95 : 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.0 : 1.25
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Khớp nối tại các đỉnh gấp khúc.
    for (var i = 1; i < points.length - 1; i++) {
      canvas.drawCircle(
        points[i],
        active ? 2.8 : 2.0,
        Paint()..color = color.withValues(alpha: active ? 0.95 : 0.5),
      );
    }
  }

  void _node(Canvas canvas, AdminTwinStageLayout layout, AdminTwinNode node) {
    final visual = visuals[node]!;
    final lit = selected == node;
    final hot = hovered == node;
    final center = layout.platform(node);
    final color = node.color;
    final accent = visual.alert > 0 ? visual.color : color;
    final lift = lit ? -5.0 : (hot ? -2.5 : 0.0);

    if (lit || hot) {
      final glow = Rect.fromCenter(
        center: center.translate(0, 5),
        width: 118,
        height: 62,
      );
      canvas.drawOval(
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              accent.withValues(alpha: lit ? 0.42 : 0.24),
              Colors.transparent,
            ],
          ).createShader(glow),
      );
    }

    IsoDraw.slab(
      canvas,
      center: center,
      rx: AdminTwinStageLayout.padRx,
      ry: AdminTwinStageLayout.padRy,
      thickness: 8,
      color: accent,
      lit: lit,
      hovered: hot,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, -1), width: 52, height: 22),
      Paint()..color = Colors.black.withValues(alpha: 0.36),
    );

    final origin = Offset(center.dx, center.dy - 4 + lift);
    switch (node) {
      case AdminTwinNode.orders:
        _orders(canvas, origin, color, lit || hot);
      case AdminTwinNode.fleet:
        _fleet(canvas, origin, color, lit || hot);
      case AdminTwinNode.customers:
        _customers(canvas, origin, color, lit || hot);
      case AdminTwinNode.finance:
        _finance(canvas, origin, color, lit || hot);
      case AdminTwinNode.cases:
        _cases(canvas, origin, color, lit || hot);
      case AdminTwinNode.reviews:
        _reviews(canvas, origin, color, lit || hot);
    }
  }

  void _orders(Canvas canvas, Offset o, Color color, bool lit) {
    IsoDraw.box(
      canvas,
      base: o.translate(-15, 7),
      rx: 11,
      ry: 6,
      height: 12,
      color: color,
      lit: lit,
    );
    IsoDraw.box(
      canvas,
      base: o.translate(9, 4),
      rx: 13,
      ry: 7,
      height: 22,
      color: color,
      lit: lit,
      windows: 2,
    );
    IsoDraw.box(
      canvas,
      base: o.translate(-3, 14),
      rx: 9,
      ry: 5,
      height: 8,
      color: Colors.white,
      edge: color,
      lit: true,
    );
  }

  void _fleet(Canvas canvas, Offset o, Color color, bool lit) {
    for (var i = -1; i <= 1; i++) {
      IsoDraw.box(
        canvas,
        base: o.translate(i * 15.0, 8 + i * 2.2),
        rx: 7,
        ry: 4.2,
        height: 10,
        color: color,
        lit: lit,
      );
      canvas.drawCircle(
        o.translate(i * 15.0 + 4.5, 6 + i * 2.2),
        1.6,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
    IsoDraw.box(
      canvas,
      base: o.translate(0, -11),
      rx: 23,
      ry: 11.5,
      height: 4,
      color: color,
      lit: true,
    );
    canvas.drawCircle(o.translate(0, -21), 2.5, Paint()..color = Colors.white);
  }

  void _customers(Canvas canvas, Offset o, Color color, bool lit) {
    IsoDraw.box(
      canvas,
      base: o.translate(-16, 6),
      rx: 9.5,
      ry: 5,
      height: 15,
      color: color,
      lit: lit,
      windows: 2,
    );
    IsoDraw.box(
      canvas,
      base: o.translate(1, 2),
      rx: 10.5,
      ry: 5.5,
      height: 25,
      color: color,
      lit: lit,
      windows: 3,
    );
    IsoDraw.box(
      canvas,
      base: o.translate(18, 8),
      rx: 8.5,
      ry: 4.6,
      height: 13,
      color: color,
      lit: lit,
      windows: 1,
    );
    for (var i = 0; i < 3; i++) {
      final pt = o.translate(-13 + i * 13.0, -30 - (i == 1 ? 4.0 : 0.0));
      canvas.drawCircle(pt, 3.0, Paint()..color = color.withValues(alpha: 0.35));
      canvas.drawCircle(pt, 1.5, Paint()..color = Colors.white);
    }
  }

  void _finance(Canvas canvas, Offset o, Color color, bool lit) {
    for (var s = 0; s < 3; s++) {
      for (var k = 0; k < 2 + s; k++) {
        IsoDraw.disc(
          canvas,
          center: o.translate(-16 + s * 16.0, 9 - k * 4.8 + s * 0.9),
          rx: 8,
          ry: 4.1,
          depth: 3.8,
          topColor: Color.lerp(
            const Color(0xFF123B3A),
            color,
            lit ? 0.72 : 0.52,
          )!,
          sideColor: const Color(0xFF06241F),
          rimColor: color,
        );
      }
    }
    final topCoin = o.translate(0, -30);
    canvas.drawCircle(
      topCoin,
      8.5,
      Paint()..color = color.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      topCoin,
      5.2,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  void _cases(Canvas canvas, Offset o, Color color, bool lit) {
    IsoDraw.box(
      canvas,
      base: o.translate(0, 9),
      rx: 18,
      ry: 9,
      height: 9,
      color: color,
      lit: lit,
      windows: 1,
    );
    IsoDraw.box(
      canvas,
      base: o.translate(0, 0),
      rx: 5.5,
      ry: 3.2,
      height: 14,
      color: color,
      lit: true,
    );
    final c = o.translate(0, -17);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 46, height: 22),
      Paint()
        ..color = color.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawCircle(c, 2.4, Paint()..color = Colors.white);
  }

  void _reviews(Canvas canvas, Offset o, Color color, bool lit) {
    IsoDraw.box(
      canvas,
      base: o.translate(0, 9),
      rx: 16,
      ry: 8.5,
      height: 9,
      color: color,
      lit: lit,
    );
    final big = o.translate(0, -23);
    canvas.drawCircle(big, 15, Paint()..color = color.withValues(alpha: 0.2));
    canvas.drawPath(
      IsoDraw.star(big, 12.5, 5.2),
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
    canvas.drawPath(
      IsoDraw.star(big, 12.5, 5.2),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (final dx in [-22.0, 22.0]) {
      canvas.drawPath(
        IsoDraw.star(o.translate(dx, -11), 4.6, 2.0),
        Paint()..color = color.withValues(alpha: 0.85),
      );
    }
  }

  void _coreStatic(Canvas canvas, Offset center) {
    // Đế lõi hai tầng isometric.
    IsoDraw.disc(
      canvas,
      center: center.translate(0, 24),
      rx: 56,
      ry: 28,
      depth: 8,
      topColor: const Color(0xFF0A1F3A),
      sideColor: const Color(0xFF040E20),
      rimColor: coreColor.withValues(alpha: 0.65),
    );
    IsoDraw.disc(
      canvas,
      center: center.translate(0, 15),
      rx: 40,
      ry: 20,
      depth: 5,
      topColor: Color.lerp(const Color(0xFF0E294A), coreColor, 0.25)!,
      sideColor: const Color(0xFF06152B),
      rimColor: coreColor,
    );

    // Chùm sáng hologram nâng cầu lõi.
    final beam = Path()
      ..moveTo(center.dx - 28, center.dy + 12)
      ..lineTo(center.dx - 20, center.dy - 46)
      ..lineTo(center.dx + 20, center.dy - 46)
      ..lineTo(center.dx + 28, center.dy + 12)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            coreColor.withValues(alpha: 0.28),
            coreColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(center.dx - 30, center.dy - 48, 60, 62)),
    );

    final orb = Offset(center.dx, center.dy - 18);
    // Hào quang lõi.
    canvas.drawCircle(
      orb,
      40,
      Paint()
        ..shader = RadialGradient(
          colors: [coreColor.withValues(alpha: 0.28), Colors.transparent],
        ).createShader(Rect.fromCircle(center: orb, radius: 40)),
    );
    // Vòng nền đo tỷ lệ thành công.
    canvas.drawCircle(
      orb,
      33,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Vòng cung tiến độ tỷ lệ thành công.
    canvas.drawArc(
      Rect.fromCircle(center: orb, radius: 33),
      -math.pi / 2,
      math.pi * 2 * health.clamp(0.05, 1.0),
      false,
      Paint()
        ..color = coreColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    // Cầu lõi kính tối tinh xảo.
    canvas.drawCircle(
      orb,
      26,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          colors: [
            Color.lerp(Colors.white, coreColor, 0.35)!,
            Color.lerp(coreColor, const Color(0xFF081B36), 0.45)!,
            const Color(0xFF041024),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: orb, radius: 26)),
    );
    canvas.drawCircle(
      orb,
      26,
      Paint()
        ..color = coreColor.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant AdminTwinStageStaticPainter old) {
    if (old.selected != selected ||
        old.hovered != hovered ||
        old.health != health ||
        old.coreColor != coreColor) {
      return true;
    }
    if (old.visuals.length != visuals.length) return true;
    for (final entry in visuals.entries) {
      if (old.visuals[entry.key] != entry.value) return true;
    }
    return false;
  }
}

/// Lớp nhịp động SIÊU NHẸ (chỉ vẽ các hạt truyền tín hiệu + vòng quét quỹ đạo).
/// Nhận trực tiếp [Animation] qua `super(repaint: animation)` nên KHÔNG kích hoạt
/// widget rebuild nào mỗi khung hình.
class AdminTwinStagePulsePainter extends CustomPainter {
  AdminTwinStagePulsePainter({
    required this.animation,
    required this.visuals,
    required this.hovered,
    required this.coreColor,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Map<AdminTwinNode, AdminTwinVisual> visuals;
  final AdminTwinNode? hovered;
  final Color coreColor;

  final _haloPaint = Paint()..style = PaintingStyle.fill;
  final _dotPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.92)
    ..style = PaintingStyle.fill;
  final _arcPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = animation.value;
    final t = phase * math.pi * 2;
    final layout = AdminTwinStageLayout(size);
    final core = layout.core;

    // 1) Hai vòng cung quay chậm quanh lõi trung tâm.
    _arcPaint.color = coreColor.withValues(alpha: 0.55);
    final orbit = Rect.fromCenter(
      center: core.translate(0, 6),
      width: 102,
      height: 52,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(orbit, t + i * (math.pi * 2 / 3), math.pi / 4, false, _arcPaint);
    }

    // 2) Hạt dữ liệu chạy dọc 6 tuyến cáp quang + sóng cảnh báo trên phân hệ có lỗi.
    for (final node in AdminTwinNode.values) {
      final visual = visuals[node]!;
      final active = hovered == node;
      final color = visual.alert > 0 ? visual.color : node.color;
      final points = layout.conduitPoints(node);

      final pulseCount = (active || visual.alert > 0) ? 2 : 1;
      final speed = visual.alert > 0 ? 1.5 : 1.0;
      _haloPaint.color = color.withValues(alpha: active ? 0.38 : 0.26);

      for (var i = 0; i < pulseCount; i++) {
        final pos = IsoDraw.samplePolyline(
          points,
          ((phase * speed) + i / pulseCount + node.index * 0.13) % 1,
        );
        canvas.drawCircle(pos, active ? 5.5 : 4.0, _haloPaint);
        canvas.drawCircle(pos, active ? 2.4 : 1.8, _dotPaint);
      }

      if (visual.alert > 0) {
        final wave = (phase * 2 + node.index * 0.2) % 1;
        IsoDraw.diamondOutline(
          canvas,
          center: layout.platform(node).translate(0, 4),
          rx: AdminTwinStageLayout.padRx + 4 + wave * 14,
          ry: AdminTwinStageLayout.padRy + 2 + wave * 7,
          color: visual.color.withValues(alpha: (1 - wave) * 0.6),
          strokeWidth: 1.2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant AdminTwinStagePulsePainter old) =>
      old.hovered != hovered ||
      old.coreColor != coreColor ||
      old.visuals != visuals;
}

/// Màu lõi theo mức cảnh báo cao nhất của các phân hệ.
Color adminTwinCoreColor(Iterable<AdminTwinVisual> visuals) {
  final worst = visuals.fold<int>(0, (m, v) => v.alert > m ? v.alert : m);
  return switch (worst) {
    2 => ReviewHudColors.red,
    1 => ReviewHudColors.amber,
    _ => ReviewHudColors.cyan,
  };
}
