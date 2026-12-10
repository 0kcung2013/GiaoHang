import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../home/driver_home_strings.dart';
import '../../widgets/driver_ui_tokens.dart';
import '../free_pick_strings.dart';

/// Thanh hành động ở cuối màn FreePick khi tài xế đang offline.
class FreePickOfflineOnlineBar extends StatelessWidget {
  const FreePickOfflineOnlineBar({
    super.key,
    required this.canGoOnline,
    required this.isGoingOnline,
    required this.onGoOnline,
    this.disabledReason,
    this.isCheckingStatus = false,
    this.hasStatusError = false,
    this.onRetryStatus,
  });

  final bool canGoOnline;
  final bool isGoingOnline;
  final VoidCallback onGoOnline;
  final String? disabledReason;
  final bool isCheckingStatus;
  final bool hasStatusError;
  final VoidCallback? onRetryStatus;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final statusMessage = hasStatusError
        ? DriverHomeStrings.coldStartErrorTitle
        : isCheckingStatus
        ? DriverHomeStrings.acceptanceChecking
        : disabledReason ?? FreePickStrings.goOnlineHint;
    final statusColor = hasStatusError || disabledReason != null
        ? DriverColors.error
        : DriverColors.textSecondary;
    final statusIcon = hasStatusError
        ? Icons.cloud_off_rounded
        : disabledReason != null
        ? Icons.lock_outline_rounded
        : Icons.wifi_off_rounded;

    final buttonLabel = hasStatusError
        ? DriverHomeStrings.retryAction
        : isGoingOnline
        ? FreePickStrings.goingOnlineAction
        : isCheckingStatus
        ? DriverHomeStrings.acceptanceChecking
        : FreePickStrings.goOnlineAction;

    final VoidCallback? onPressed = hasStatusError
        ? onRetryStatus
        : (canGoOnline && !isGoingOnline && !isCheckingStatus)
        ? onGoOnline
        : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl2 + bottomInset,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: DecoratedBox(
          key: const Key('free-pick-offline-online-bar'),
          decoration: BoxDecoration(
            color: DriverColors.bgCard.withValues(alpha: 0.98),
            borderRadius: DriverRadius.xl,
            border: Border.all(color: DriverColors.border),
            boxShadow: AppShadow.elevated,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(statusIcon, size: 18, color: statusColor),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        statusMessage,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  key: const Key('free-pick-go-online-button'),
                  onPressed: onPressed,
                  icon: isGoingOnline
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: DriverColors.textOnAccent,
                          ),
                        )
                      : Icon(
                          hasStatusError
                              ? Icons.refresh_rounded
                              : Icons.power_settings_new_rounded,
                        ),
                  label: Text(buttonLabel),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    backgroundColor: DriverColors.accent,
                    foregroundColor: DriverColors.textOnAccent,
                    disabledBackgroundColor: DriverColors.accent.withValues(
                      alpha: 0.45,
                    ),
                    disabledForegroundColor: DriverColors.textOnAccent
                        .withValues(alpha: 0.7),
                    shape: const RoundedRectangleBorder(
                      borderRadius: DriverRadius.full,
                    ),
                    textStyle: AppTextStyles.labelLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
