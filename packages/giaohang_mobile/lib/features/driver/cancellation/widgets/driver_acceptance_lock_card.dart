import 'package:flutter/material.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../driver_cancellation_strings.dart';
import '../models/driver_cancellation_policy.dart';
import 'driver_deadline_countdown.dart';

class DriverAcceptanceLockCard extends StatelessWidget {
  const DriverAcceptanceLockCard({
    super.key,
    required this.lockedUntil,
    required this.onExpired,
    this.now = DateTime.now,
    this.description = DriverCancellationStrings.lockDescription,
  });

  final DateTime lockedUntil;
  final VoidCallback onExpired;
  final DateTime Function() now;
  final String description;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.xl2),
    decoration: BoxDecoration(
      color: DriverColors.bgDarkCard,
      borderRadius: DriverRadius.xl,
      border: Border.all(color: DriverColors.warning.withValues(alpha: 0.4)),
    ),
    child: Column(
      children: [
        const Icon(Icons.lock_clock_rounded, color: DriverColors.warning),
        const SizedBox(height: AppSpacing.md),
        Text(
          DriverCancellationStrings.lockTitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.headingMedium.copyWith(
            color: DriverColors.textOnDark,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        DriverDeadlineCountdown(
          deadline: lockedUntil,
          totalDuration: DriverCancellationPolicy.personalLock,
          onExpired: onExpired,
          now: now,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          description,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: DriverColors.textOnDark,
          ),
        ),
      ],
    ),
  );
}
