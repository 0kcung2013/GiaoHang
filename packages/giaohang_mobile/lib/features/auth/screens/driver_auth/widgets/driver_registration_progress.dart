import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import '../driver_auth_strings.dart';

class DriverRegistrationProgress extends StatelessWidget {
  const DriverRegistrationProgress({
    super.key,
    required this.current,
    required this.total,
    required this.title,
  });
  final int current;
  final int total;
  final String title;

  @override
  Widget build(BuildContext context) {
    final step = DriverAuthStrings.step(current, total);
    return Semantics(
      label: '$step · $title',
      liveRegion: true,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl2,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Text(
              step,
              style: AppTextStyles.labelMedium.copyWith(
                color: DriverColors.accentInk,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            for (var index = 0; index < total; index++) ...[
              if (index > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppDuration.fast,
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: DriverRadius.full,
                    color: index < current
                        ? DriverColors.accent
                        : SoftMinimalismColors.outline,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
