import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import '../driver_auth_strings.dart';

class DriverAuthHeading extends StatelessWidget {
  const DriverAuthHeading(
    this.title, {
    super.key,
    required this.compact,
    this.centered = true,
  });

  final String title;
  final bool compact;
  final bool centered;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      textAlign: centered ? TextAlign.center : TextAlign.start,
      style: AppTextStyles.displayLarge.copyWith(
        fontSize: compact ? 25 : 29,
        letterSpacing: -.4,
        color: DriverColors.primary,
      ),
    ),
  );
}

/// The same helmet as the Driver launcher, on a decorative route.
class DriverAuthBrand extends StatelessWidget {
  const DriverAuthBrand({super.key, this.compact = false});

  final bool compact;
  static const _mark = 'assets/images/driver_auth_mark.png';

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${DriverAuthStrings.brand} · ${DriverAuthStrings.driver}',
    child: ExcludeSemantics(
      child: SizedBox(
        height: compact ? 64 : 112,
        child: FittedBox(
          child: CustomPaint(
            painter: const _RoutePainter(),
            child: SizedBox(
              width: 312,
              height: 112,
              child: Center(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    borderRadius: AppRadius.xl,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x260F1B2D),
                        offset: Offset(0, 8),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    _mark,
                    package: 'giaohang_mobile',
                    width: 84,
                    height: 84,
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

class _RoutePainter extends CustomPainter {
  const _RoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final route = Path()
      ..moveTo(14, 77)
      ..cubicTo(52, 78, 78, 23, 52, 24)
      ..cubicTo(26, 25, 64, 86, 114, 58)
      ..lineTo(198, 58)
      ..cubicTo(228, 27, 253, 109, 296, 48);
    final ink = Paint()
      ..color = DriverColors.accent.withValues(alpha: .6)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;
    final metric = route.computeMetrics().first;
    for (double i = 0; i < metric.length; i += 10) {
      canvas.drawPath(metric.extractPath(i, i + 4), ink);
    }
    ink
      ..color = DriverColors.accent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(14, 77), 6, ink);
    canvas.drawPath(
      Path()
        ..moveTo(296, 48)
        ..cubicTo(294, 46, 285, 37, 285, 30)
        ..arcToPoint(const Offset(307, 30), radius: const Radius.circular(11))
        ..cubicTo(307, 37, 298, 46, 296, 48),
      ink,
    );
    ink.color = DriverColors.bgCard;
    canvas.drawCircle(const Offset(296, 30), 4, ink);
    canvas.drawCircle(const Offset(14, 77), 2.5, ink);
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) => false;
}
