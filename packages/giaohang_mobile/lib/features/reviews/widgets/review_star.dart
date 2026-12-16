import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// A single vector silhouette for both the rating control and its mascot.
class ReviewStar extends StatelessWidget {
  const ReviewStar({
    super.key,
    required this.size,
    this.filled = true,
    this.expression,
  });

  final double size;
  final bool filled;
  final int? expression;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StarPainter(filled, expression),
  );
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.filled, this.expression);
  final bool filled;
  final int? expression;

  static final _star = _outline();
  static final _gold = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE579), Color(0xFFFFBF22), Color(0xFFFF8F08)],
    stops: [0, .56, 1],
  ).createShader(const Rect.fromLTWH(12, 8, 72, 82));

  static Path _outline() {
    final path = Path();
    final points = List.generate(10, (index) {
      final angle = math.pi * (index / 5 - .5);
      return const Offset(50, 52) +
          Offset.fromDirection(angle, index.isEven ? 51 : 29);
    });
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final round = i.isEven ? .29 : .14;
      final start = Offset.lerp(p, points[(i + 9) % 10], round)!;
      final end = Offset.lerp(p, points[(i + 1) % 10], round)!;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(p.dx, p.dy, end.dx, end.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.shortestSide / 100);
    if (filled) {
      canvas.drawPath(
        _star.shift(const Offset(0, 3)),
        Paint()..color = const Color(0xFFEE8706),
      );
      canvas.drawPath(_star, Paint()..shader = _gold);
      canvas.drawPath(
        Path()
          ..moveTo(41, 29)
          ..lineTo(47, 18)
          ..quadraticBezierTo(50, 13, 53, 18),
        Paint()
          ..color = const Color(0xA6FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawPath(_star, Paint()..color = const Color(0xFFFFF4DC));
      canvas.drawPath(
        _star,
        Paint()
          ..color = const Color(0xFFCD8420)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }
    if (expression != null) _paintFace(canvas, expression!);
    canvas.restore();
  }

  void _paintFace(Canvas canvas, int rating) {
    final ink = Paint()
      ..color = AppColors.primary
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.5;
    final blush = Paint()..color = const Color(0xFFFF855A);
    for (final x in [36.0, 64.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x < 50 ? 30 : 70, 58),
          width: 10,
          height: 6,
        ),
        blush,
      );
      if (rating == 5) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 4, 51)
            ..quadraticBezierTo(x, 43, x + 4, 51),
          ink..style = PaintingStyle.stroke,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 50), width: 6, height: 10),
            const Radius.circular(3),
          ),
          ink,
        );
      }
    }
    final bend = switch (rating) {
      1 => -10.0,
      2 => -5.0,
      3 => 0.0,
      5 => 15.0,
      _ => 9.0,
    };
    final y = bend < 0 ? 65.0 : 59.0;
    canvas.drawPath(
      Path()
        ..moveTo(43, y)
        ..quadraticBezierTo(50, y + bend, 57, y),
      ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8,
    );
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) =>
      oldDelegate.filled != filled || oldDelegate.expression != expression;
}
