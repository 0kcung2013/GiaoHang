import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import 'review_star.dart';

class ReviewHeader extends StatelessWidget {
  const ReviewHeader({
    super.key,
    required this.title,
    required this.trackingCode,
    required this.rating,
    this.recipientName,
  });

  final String title;
  final String trackingCode;
  final String? recipientName;
  final int rating;

  @override
  Widget build(BuildContext context) {
    final name = recipientName?.trim();
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    final style = MobileUiStyle.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.displayMedium.copyWith(
                    color: style.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 21 : 24,
                    letterSpacing: -.5,
                  ),
                ),
              ),
              if (name != null && name.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: style.primary,
                  ),
                ),
              ],
              if (trackingCode.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: SoftMinimalismColors.muted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        trackingCode,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: SoftMinimalismColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        ExcludeSemantics(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedRotation(
                turns: rating == 0 ? .035 : (rating - 3) * .018,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppDuration.normal,
                curve: AppCurve.decelerate,
                child: ReviewStar(size: compact ? 60 : 76, expression: rating),
              ),
              if (rating == 0 || rating >= 4) ...[
                Positioned(
                  top: 2,
                  left: -5,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: style.accent,
                    size: 18,
                  ),
                ),
                Positioned(
                  bottom: 10,
                  right: -3,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: style.accent,
                    size: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
