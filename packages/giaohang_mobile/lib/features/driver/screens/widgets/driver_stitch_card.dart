import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

class DriverStitchCard extends StatelessWidget {
  const DriverStitchCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.radius = AppRadius.lg,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.bgCard,
      borderRadius: radius,
      boxShadow: const [
        BoxShadow(
          color: Color(0x080B1C30),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}
