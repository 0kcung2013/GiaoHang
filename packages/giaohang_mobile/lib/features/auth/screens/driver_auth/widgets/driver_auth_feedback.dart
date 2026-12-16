import 'package:flutter/material.dart';
import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

class DriverAuthNotice extends StatelessWidget {
  const DriverAuthNotice({
    super.key,
    required this.message,
    this.error = false,
  });
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? DriverColors.error : DriverColors.textSecondary;
    return Semantics(
      liveRegion: error,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: error
              ? DriverColors.error.withValues(alpha: 0.06)
              : DriverColors.bgLight,
          borderRadius: DriverRadius.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.shield_outlined,
              size: 20,
              color: color,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.bodySmall.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DriverAuthButton extends StatelessWidget {
  const DriverAuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.loadingLabel,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: loading ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: DriverColors.accent,
      foregroundColor: DriverColors.primary,
      disabledBackgroundColor: DriverColors.accent.withValues(alpha: 0.5),
      disabledForegroundColor: DriverColors.textPrimary,
      minimumSize: const Size.fromHeight(56),
      padding: const EdgeInsets.all(AppSpacing.lg),
      shape: const RoundedRectangleBorder(borderRadius: DriverRadius.md),
      textStyle: AppTextStyles.headingSmall.copyWith(
        fontWeight: FontWeight.w700,
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: DriverColors.primary,
              semanticsLabel: loadingLabel ?? label,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
        ],
        Flexible(
          child: Text(
            loading ? loadingLabel ?? label : label,
            textAlign: TextAlign.center,
          ),
        ),
        if (!loading) ...[
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.arrow_forward_rounded, size: 21),
        ],
      ],
    ),
  );
}
