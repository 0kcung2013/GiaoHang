import 'package:flutter/material.dart';
import 'driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../core/location/driver_location_producer_policy.dart';

class DriverGpsLocationActions extends StatelessWidget {
  const DriverGpsLocationActions({
    super.key,
    required this.applyingMode,
    required this.canUseDemo,
    required this.onUseDemoCurrentPosition,
    required this.onUseDemoHcm,
    this.enabled = true,
  });

  final DriverLocationMode? applyingMode;
  final bool canUseDemo;
  final bool enabled;
  final VoidCallback onUseDemoCurrentPosition;
  final VoidCallback onUseDemoHcm;

  @override
  Widget build(BuildContext context) {
    final isApplying = applyingMode != null || !enabled;
    final demoLabel = applyingMode == DriverLocationMode.demoHcm
        ? 'Đang áp dụng demo...'
        : 'Dùng vị trí demo TP.HCM';
    final currentDemoLabel =
        applyingMode == DriverLocationMode.demoCurrentPosition
        ? 'Đang bật mô phỏng...'
        : 'Mô phỏng từ vị trí hiện tại';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: OutlinedButton.icon(
            key: const ValueKey('use-demo-current-position'),
            onPressed: isApplying ? null : onUseDemoCurrentPosition,
            icon: const Icon(Icons.route_rounded),
            label: Text(currentDemoLabel),
            style: OutlinedButton.styleFrom(
              foregroundColor: DriverColors.accentInk,
              disabledForegroundColor: DriverColors.textMuted,
              side: BorderSide(
                color: isApplying
                    ? DriverColors.border
                    : DriverColors.accent.withValues(alpha: 0.45),
              ),
              textStyle: AppTextStyles.labelLarge,
              shape: RoundedRectangleBorder(borderRadius: DriverRadius.full),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: FilledButton.icon(
            key: const ValueKey('use-demo-hcm'),
            onPressed: isApplying || !canUseDemo ? null : onUseDemoHcm,
            icon: const Icon(Icons.location_city_rounded),
            label: Text(demoLabel),
            style: FilledButton.styleFrom(
              backgroundColor: DriverColors.accent,
              foregroundColor: DriverColors.textOnAccent,
              disabledBackgroundColor: DriverColors.accentLight,
              disabledForegroundColor: DriverColors.textMuted,
              textStyle: AppTextStyles.labelLarge,
              shape: RoundedRectangleBorder(borderRadius: DriverRadius.full),
            ),
          ),
        ),
      ],
    );
  }
}
