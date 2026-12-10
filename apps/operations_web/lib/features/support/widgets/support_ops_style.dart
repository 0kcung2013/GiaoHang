import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Unified Light Operations UI palette for all CSKH (Support) screens in operations_web.
/// Ocean Blue primary accent (#0284C7 / #0369A1), cool slate workspace (#F6F8FB),
/// crisp white cards (#FFFFFF) with subtle #E2E8F0 borders.
abstract final class SupportOpsColors {
  static const accent = Color(0xFF0284C7);
  static const accentDark = Color(0xFF0369A1);
  static const accentSoft = Color(0xFFE0F2FE);
  static const accentBorder = Color(0xFF7DD3FC);

  static const workspaceBg = Color(0xFFF6F8FB);
  static const cardBg = Color(0xFFFFFFFF);
  static const cardBorder = Color(0xFFE2E8F0);
  static const cardHover = Color(0xFFF8FAFC);
  static const selectedBg = Color(0xFFF0F9FF);

  static const ink = Color(0xFF0F172A);
  static const inkSecondary = Color(0xFF475569);
  static const inkMuted = Color(0xFF64748B);
  static const subtleBg = Color(0xFFF1F5F9);

  static const criticalBg = Color(0xFFFEF2F2);
  static const criticalText = Color(0xFFDC2626);
  static const criticalBorder = Color(0xFFFECACA);

  static const warningBg = Color(0xFFFFFBEB);
  static const warningText = Color(0xFFD97706);
  static const warningBorder = Color(0xFFFDE68A);

  static const successBg = Color(0xFFF0FDF4);
  static const successText = Color(0xFF15803D);
  static const successBorder = Color(0xFFBBF7D0);

  static const infoBg = Color(0xFFEFF6FF);
  static const infoText = Color(0xFF1D4ED8);
  static const infoBorder = Color(0xFFBFDBFE);
}

/// Reusable empty detail workspace panel for 3-column CSKH queues.
class SupportOpsEmptyDetail extends StatelessWidget {
  const SupportOpsEmptyDetail({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.steps = const [],
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<({String title, String subtitle})> steps;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: SupportOpsColors.workspaceBg,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl2),
            decoration: BoxDecoration(
              color: SupportOpsColors.cardBg,
              borderRadius: AppRadius.lg,
              border: Border.all(color: SupportOpsColors.cardBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: SupportOpsColors.accentSoft,
                      borderRadius: AppRadius.md,
                      border: Border.all(color: SupportOpsColors.accentBorder),
                    ),
                    child: Icon(
                      icon,
                      size: 26,
                      color: SupportOpsColors.accentDark,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: SupportOpsColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: SupportOpsColors.inkMuted,
                  ),
                ),
                if (steps.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: SupportOpsColors.workspaceBg,
                      borderRadius: AppRadius.md,
                      border: Border.all(color: SupportOpsColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < steps.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: SupportOpsColors.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      steps[i].title,
                                      style: AppTextStyles.labelMedium.copyWith(
                                        color: SupportOpsColors.ink,
                                      ),
                                    ),
                                    Text(
                                      steps[i].subtitle,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: SupportOpsColors.inkSecondary,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Reusable white bordered card surface for CSKH filter bars and sections.
class SupportOpsSurface extends StatelessWidget {
  const SupportOpsSurface({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: SupportOpsColors.cardBg,
      borderRadius: AppRadius.md,
      border: Border.all(color: SupportOpsColors.cardBorder),
    ),
    child: child,
  );
}
