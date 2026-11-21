import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../dashboard_strings.dart';

class DashboardLoading extends StatelessWidget {
  const DashboardLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return _DashboardNotice(
      label: DashboardStrings.loadingDeliveries,
      liveRegion: true,
      leading: reducedMotion
          ? const Icon(Icons.schedule_rounded, size: 20)
          : const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
    );
  }
}

class DashboardEmpty extends StatelessWidget {
  const DashboardEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return const _DashboardNotice(
      label: DashboardStrings.noActiveDeliveries,
      leading: Icon(Icons.inventory_2_outlined, size: 20),
    );
  }
}

class DashboardError extends StatelessWidget {
  const DashboardError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _DashboardNotice(
      label: DashboardStrings.deliveriesUnavailable,
      liveRegion: true,
      leading: const Icon(
        Icons.signal_wifi_off_rounded,
        color: AppColors.error,
        size: 20,
      ),
      action: TextButton(
        onPressed: onRetry,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 48),
          textStyle: AppTextStyles.labelMedium,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        ),
        child: const Text(DashboardStrings.retry),
      ),
    );
  }
}

class DashboardLoginRequired extends StatelessWidget {
  const DashboardLoginRequired({super.key});

  @override
  Widget build(BuildContext context) {
    return const _DashboardNotice(
      label: DashboardStrings.loginRequired,
      leading: Icon(Icons.lock_outline_rounded, size: 20),
    );
  }
}

class _DashboardNotice extends StatelessWidget {
  const _DashboardNotice({
    required this.label,
    required this.leading,
    this.liveRegion = false,
    this.action,
  });

  final String label;
  final Widget leading;
  final bool liveRegion;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.bgWarm,
                borderRadius: AppRadius.md,
              ),
              child: Center(child: leading),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Semantics(
                liveRegion: liveRegion,
                child: Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: AppSpacing.sm),
            action!,
          ],
        ],
      ),
    );
  }
}
