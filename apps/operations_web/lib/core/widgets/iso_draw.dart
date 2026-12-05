import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Primitive vẽ khối isometric (3D) dùng chung cho các mô hình Digital Twin.
///
/// Toàn bộ hàm vẽ tại chỗ lên [Canvas], không giữ trạng thái; chuyển động 4D do
/// painter gọi truyền vào qua pha thời gian.
abstract final class IsoDraw {
  static const _deep = Color(0xFF071428);
  static const _mid = Color(0xFF0C1E38);
  static const _top = Color(0xFF1A3A60);

  /// Khối hộp có mặt đỉnh, mặt trái, mặt phải, viền sáng và hàng cửa sổ.
  static void box(
    Canvas canvas, {
    required Offset base,
    required double rx,
    required double ry,
    required double height,
    required Color color,
    Color? edge,
    bool lit = false,
    int windows = 0,
  }) {
    final edgeColor = edge ?? color;
    final bTop = Offset(base.dx, base.dy - ry);
    final bRight = Offset(base.dx + rx, base.dy);
    final bBottom = Offset(base.dx, base.dy + ry);
    final bLeft = Offset(base.dx - rx, base.dy);
    final tTop = bTop.translate(0, -height);
    final tRight = bRight.translate(0, -height);
    final tBottom = bBottom.translate(0, -height);
    final tLeft = bLeft.translate(0, -height);

    Path quad(Offset a, Offset b, Offset c, Offset d) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();

    final leftFace = quad(tLeft, tBottom, bBottom, bLeft);
    final rightFace = quad(tBottom, tRight, bRight, bBottom);
    final topFace = quad(tTop, tRight, tBottom, tLeft);

    canvas.drawPath(
      leftFace,
      Paint()..color = Color.lerp(_mid, color, lit ? 0.42 : 0.24)!,
    );
    canvas.drawPath(
      rightFace,
      Paint()..color = Color.lerp(_deep, color, lit ? 0.28 : 0.14)!,
    );
    canvas.drawPath(
      topFace,
      Paint()..color = Color.lerp(_top, color, lit ? 0.65 : 0.40)!,
    );

    if (windows > 0) {
      final winPaint = Paint()
        ..color = Colors.white.withValues(alpha: lit ? 0.52 : 0.28)
        ..strokeWidth = 1.2;
      for (var i = 1; i <= windows; i++) {
        final y = height * (i / (windows + 1));
        canvas.drawLine(
          Offset.lerp(bLeft, bBottom, 0.2)!.translate(0, -y),
          Offset.lerp(bLeft, bBottom, 0.8)!.translate(0, -y),
          winPaint,
        );
        canvas.drawLine(
          Offset.lerp(bBottom, bRight, 0.2)!.translate(0, -y),
          Offset.lerp(bBottom, bRight, 0.8)!.translate(0, -y),
          winPaint,
        );
      }
    }

    final border = Paint()
      ..color = edgeColor.withValues(alpha: lit ? 0.9 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95;
    canvas.drawPath(topFace, border);
    canvas.drawLine(tLeft, bLeft, border);
    canvas.drawLine(tBottom, bBottom, border);
    canvas.drawLine(tRight, bRight, border);
  }

  /// Bệ kim cương có độ dày và viền neon.
  static void slab(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required double thickness,
    required Color color,
    bool lit = false,
    bool hovered = false,
  }) {
    final top = Offset(center.dx, center.dy - ry);
    final right = Offset(center.dx + rx, center.dy);
    final bottom = Offset(center.dx, center.dy + ry);
    final left = Offset(center.dx - rx, center.dy);
    final leftSide = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(bottom.dx, bottom.dy + thickness)
      ..lineTo(left.dx, left.dy + thickness)
      ..close();
    final rightSide = Path()
      ..moveTo(bottom.dx, bottom.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(right.dx, right.dy + thickness)
      ..lineTo(bottom.dx, bottom.dy + thickness)
      ..close();
    final face = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();
    canvas.drawPath(
      leftSide,
      Paint()
        ..color = lit
            ? Color.lerp(const Color(0xFF0A1D36), color, 0.36)!
            : const Color(0xFF071429),
    );
    canvas.drawPath(
      rightSide,
      Paint()
        ..color = lit
            ? Color.lerp(const Color(0xFF07152B), color, 0.24)!
            : const Color(0xFF040D1E),
    );
    canvas.drawPath(
      face,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: lit
                  ? [
                      Color.lerp(const Color(0xFF102B4D), color, 0.42)!,
                      Color.lerp(const Color(0xFF07162E), color, 0.18)!,
                    ]
                  : const [Color(0xFF0F2544), Color(0xFF08162D)],
            ).createShader(
              Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
            ),
    );
    canvas.drawPath(
      face,
      Paint()
        ..color = color.withValues(
          alpha: lit
              ? 0.98
              : hovered
              ? 0.72
              : 0.45,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = lit ? 2.0 : 1.2,
    );
  }

  static void diamondOutline(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required Color color,
    double strokeWidth = 1.4,
  }) {
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy - ry)
        ..lineTo(center.dx + rx, center.dy)
        ..lineTo(center.dx, center.dy + ry)
        ..lineTo(center.dx - rx, center.dy)
        ..close(),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  /// Trụ tròn isometric (đồng xu, đế lõi).
  static void disc(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required double depth,
    required Color topColor,
    required Color sideColor,
    required Color rimColor,
  }) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, depth),
        width: rx * 2,
        height: ry * 2,
      ),
      Paint()..color = sideColor,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx - rx,
        center.dy,
        center.dx + rx,
        center.dy + depth,
      ),
      Paint()..color = sideColor,
    );
    final topRect = Rect.fromCenter(
      center: center,
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(topRect, Paint()..color = topColor);
    canvas.drawOval(
      topRect,
      Paint()
        ..color = rimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  /// Ngôi sao 5 cánh (đánh giá).
  static Path star(Offset center, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  /// Điểm nằm ở tỷ lệ [t] (0..1) dọc theo đường gấp khúc [points].
  static Offset samplePolyline(List<Offset> points, double t) {
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      final d = (points[i + 1] - points[i]).distance;
      lengths.add(d);
      total += d;
    }
    if (total <= 0) return points.first;
    var dist = t.clamp(0.0, 1.0) * total;
    for (var i = 0; i < lengths.length; i++) {
      if (dist <= lengths[i] || i == lengths.length - 1) {
        final local = lengths[i] <= 0
            ? 0.0
            : (dist / lengths[i]).clamp(0.0, 1.0);
        return Offset.lerp(points[i], points[i + 1], local)!;
      }
      dist -= lengths[i];
    }
    return points.last;
  }
}
