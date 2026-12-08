import 'package:flutter/material.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../driver_cancellation_strings.dart';
import '../models/driver_cancellation_policy.dart';
import '../../violations/driver_goods_recovery_summary.dart';
import 'driver_deadline_countdown.dart';

class DriverAcceptanceLockCard extends StatelessWidget {
  const DriverAcceptanceLockCard({
    super.key,
    required this.lockedUntil,
    required this.onExpired,
    this.now = DateTime.now,
    this.description = DriverCancellationStrings.lockDescription,
    this.goodsRecoveryUntil,
    this.operationalLockUntil,
  });

  final DateTime lockedUntil;
  final VoidCallback onExpired;
  final DateTime Function() now;
  final String description;
  final DateTime? goodsRecoveryUntil;
  final DateTime? operationalLockUntil;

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
        if (goodsRecoveryUntil?.isAfter(now()) ?? false)
          Column(
            spacing: AppSpacing.sm,
            children: [
              Text(
                'Mở nhận đơn · ${driverRecoveryTime(lockedUntil.toIso8601String())} (GMT+7)',
                textAlign: TextAlign.center,
                style: AppTextStyles.labelLarge.copyWith(
                  color: DriverColors.textOnDark,
                ),
              ),
              if (operationalLockUntil?.isAfter(now()) ?? false)
                Text(
                  'Truy thu · ${driverRecoveryTime(goodsRecoveryUntil!.toIso8601String())}\n'
                  'Khóa vận hành · ${driverRecoveryTime(operationalLockUntil!.toIso8601String())}',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.textOnDark,
                  ),
                ),
            ],
          )
        else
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
