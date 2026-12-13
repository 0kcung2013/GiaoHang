import 'package:flutter/material.dart';
import 'driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'driver_gps_debug_strings.dart';

class DriverGpsLoadingState extends StatelessWidget {
  const DriverGpsLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(DriverGpsDebugStrings.loading, style: AppTextStyles.headingSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          DriverGpsDebugStrings.loadingHint,
          style: AppTextStyles.bodySmall.copyWith(
            color: DriverColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        ...List.generate(
          3,
          (index) => Container(
            height: index == 0 ? 224 : 78,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: DriverColors.bgLight,
              borderRadius: DriverRadius.lg,
              border: Border.all(color: DriverColors.border),
            ),
          ),
        ),
      ],
    );
  }
}

class DriverGpsErrorState extends StatelessWidget {
  const DriverGpsErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.onUseDemoHcm,
    this.applyingDemo = false,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onUseDemoHcm;
  final bool applyingDemo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      decoration: BoxDecoration(
        color: DriverColors.error.withValues(alpha: 0.07),
        borderRadius: DriverRadius.xl,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.location_off_rounded,
            color: DriverColors.error,
            size: 40,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Không thể xác định vị trí',
            textAlign: TextAlign.center,
            style: AppTextStyles.headingSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: DriverColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: applyingDemo ? null : onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                'Thử lại',
                style: AppTextStyles.labelMedium.copyWith(
                  color: DriverColors.textOnAccent,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: DriverColors.accent,
                foregroundColor: DriverColors.textOnAccent,
                shape: RoundedRectangleBorder(borderRadius: DriverRadius.full),
              ),
            ),
          ),
          if (onUseDemoHcm != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                key: const ValueKey('error-use-demo-hcm'),
                onPressed: applyingDemo ? null : onUseDemoHcm,
                icon: const Icon(Icons.location_city_rounded),
                label: Text(
                  applyingDemo
                      ? 'Đang áp dụng demo...'
                      : 'Dùng vị trí demo TP.HCM',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: DriverColors.accentInk,
                  side: BorderSide(
                    color: DriverColors.accent.withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: DriverRadius.full,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
