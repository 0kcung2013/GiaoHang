import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/admin_strings.dart';

/// Khung bọc chuẩn Digital Twin HUD cho mọi màn hình Admin.
/// Cô lập nền lưới bằng `RepaintBoundary` để cuộn mượt trên Flutter Web.
class AdminHudPage extends StatelessWidget {
  const AdminHudPage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: reviewHudThemeData(Theme.of(context)),
    child: SizedBox.expand(
      child: RepaintBoundary(child: ReviewHudBackdrop(child: child)),
    ),
  );
}

class AdminSurface extends StatelessWidget {
  const AdminSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.accent = ReviewHudColors.cyan,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: AppRadius.lg,
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xEB071428),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ReviewHudColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 2,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accent.withValues(alpha: 0.72),
                  accent.withValues(alpha: 0.12),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.35, 1.0],
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class AdminFailure extends StatelessWidget {
  const AdminFailure({
    super.key,
    required this.onRetry,
    this.message = AdminStrings.loadError,
  });
  final VoidCallback onRetry;
  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 32,
            color: isDark ? ReviewHudColors.amber : AppColors.textSecondary,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? ReviewHudColors.text : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(AdminStrings.retry),
          ),
        ],
      ),
    );
    return isDark
        ? AdminSurface(accent: ReviewHudColors.amber, child: content)
        : content;
  }
}

class AdminHeading extends StatelessWidget {
  const AdminHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isDark) ...[
                  Container(
                    width: 4,
                    height: 22,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: ReviewHudColors.cyan,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
                Flexible(
                  child: Text(
                    title,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: isDark ? Colors.white : null,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle!,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        );
        if (constraints.maxWidth < 500 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (action != null) ...[
                const SizedBox(height: AppSpacing.md),
                action!,
              ],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            if (action != null) ...[
              const SizedBox(width: AppSpacing.lg),
              action!,
            ],
          ],
        );
      },
    );
  }
}
