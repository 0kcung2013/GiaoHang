import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Signature GiaoHang AI Assistant brand emblem:
/// Deep Navy → Vibrant Orange gradient squircle with a crisp chat-sparkle mark.
class AssistantBrandIcon extends StatelessWidget {
  const AssistantBrandIcon({super.key, this.size = 36, this.elevated = false});

  final double size;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.30;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF1E3A5F), AppColors.accent],
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: size * 0.54,
            color: AppColors.textOnAccent,
          ),
          Positioned(
            right: size * 0.14,
            bottom: size * 0.14,
            child: Container(
              width: size * 0.22,
              height: size * 0.22,
              decoration: BoxDecoration(
                color: AppColors.accentLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary,
                  width: size > 30 ? 1.5 : 1.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
