import 'package:flutter/material.dart';
import '../theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// The tip, rather than the badge's centre, is anchored to the map coordinate.
class DeliveryStopMarker extends StatelessWidget {
  const DeliveryStopMarker({
    super.key,
    required this.color,
    required this.badge,
    required this.label,
  });
  static const width = 40.0;
  static const height = 50.0;
  final Color color;
  final String badge;
  final String label;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: const Offset(0, -height / 2),
    child: Semantics(
      image: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: SizedBox(
          width: width,
          height: height,
          child: CustomPaint(
            painter: _PinPainter(color),
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: MobileUiStyle.of(context).bgCard,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badge,
                    textScaler: TextScaler.noScaling,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: MobileUiStyle.of(context).primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(20, 50)
      ..cubicTo(16, 43, 2, 32, 2, 20)
      ..cubicTo(2, 10, 10, 2, 20, 2)
      ..cubicTo(30, 2, 38, 10, 38, 20)
      ..cubicTo(38, 32, 24, 43, 20, 50)
      ..close();
    canvas.drawShadow(path, AppColors.primary.withValues(alpha: 0.25), 3, true);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.bgCard
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PinPainter oldDelegate) => color != oldDelegate.color;
}
