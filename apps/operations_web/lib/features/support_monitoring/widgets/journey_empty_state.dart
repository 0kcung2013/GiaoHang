import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../constants/journey_palette.dart';
import '../constants/journey_strings.dart';

class JourneyEmptyState extends StatelessWidget {
  const JourneyEmptyState({
    required this.title,
    this.subtitle,
    this.onRetry,
    super.key,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: JourneyPalette.accent.withValues(alpha: .08),
              borderRadius: AppRadius.lg,
            ),
            child: const Icon(
              Icons.route_rounded,
              size: 32,
              color: JourneyPalette.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headingSmall.copyWith(
              color: JourneyPalette.ink,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: JourneyPalette.inkSecondary,
              ),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(JourneyStrings.retry),
            ),
          ],
        ],
      ),
    ),
  );
}
