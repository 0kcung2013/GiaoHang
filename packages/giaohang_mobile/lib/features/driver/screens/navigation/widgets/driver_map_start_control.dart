import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

class DriverMapStartControl extends StatelessWidget {
  const DriverMapStartControl({
    required this.running,
    required this.onStart,
    this.onStop,
    super.key,
  });

  static const startLabel = 'Start';
  static const runningLabel = 'Stop';

  final bool running;
  final VoidCallback? onStart;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final enabled = (running ? onStop : onStart) != null;
    final backgroundColor = !enabled
        ? DriverColors.bgCard
        : running
        ? DriverColors.bgCard
        : DriverColors.primary;
    final foregroundColor = !enabled
        ? DriverColors.textSecondary
        : running
        ? DriverColors.primary
        : DriverColors.textOnDark;
    final iconColor = !enabled
        ? DriverColors.textSecondary
        : running
        ? DriverColors.error
        : DriverColors.accent;
    final borderColor = !enabled
        ? DriverColors.border
        : running
        ? DriverColors.error.withValues(alpha: 0.35)
        : Colors.white.withValues(alpha: 0.14);

    return Tooltip(
      message: running ? 'Dừng di chuyển' : 'Bắt đầu di chuyển',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: DriverRadius.full,
          boxShadow: AppShadow.card,
        ),
        child: FilledButton.icon(
          key: const ValueKey('driver-map-start'),
          onPressed: running ? onStop : onStart,
          icon: Icon(
            running ? Icons.stop_rounded : Icons.play_arrow_rounded,
            size: 20,
            color: iconColor,
          ),
          label: Text(
            running ? runningLabel : startLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          style: FilledButton.styleFrom(
            textStyle: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w700,
            ),
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            disabledBackgroundColor: DriverColors.bgCard,
            disabledForegroundColor: DriverColors.textSecondary,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            minimumSize: const Size(88, 48),
            side: BorderSide(color: borderColor, width: 1),
            shape: const RoundedRectangleBorder(
              borderRadius: DriverRadius.full,
            ),
          ),
        ),
      ),
    );
  }
}
