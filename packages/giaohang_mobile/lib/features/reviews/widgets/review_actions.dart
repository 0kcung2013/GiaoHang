import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../review_strings.dart';

class ReviewActions extends StatelessWidget {
  const ReviewActions({
    super.key,
    required this.submitting,
    required this.onSubmit,
    required this.onSkip,
  });

  final bool submitting;
  final VoidCallback? onSubmit;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final skip = TextButton(
      onPressed: submitting ? null : onSkip,
      style: TextButton.styleFrom(
        foregroundColor: SoftMinimalismColors.muted,
        textStyle: AppTextStyles.labelLarge,
        minimumSize: const Size(84, 52),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      child: const Text(ReviewStrings.skip),
    );
    final submit = ElevatedButton(
      onPressed: submitting ? null : onSubmit,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: style.accent,
        foregroundColor: style.primary,
        disabledBackgroundColor: SoftMinimalismColors.accentTint,
        disabledForegroundColor: SoftMinimalismColors.accentInk,
        elevation: 0,
        textStyle: AppTextStyles.labelLarge.copyWith(
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      ),
      child: submitting
          ? Semantics(
              label: ReviewStrings.submitting,
              liveRegion: true,
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: style.primary,
                ),
              ),
            )
          : const Text(ReviewStrings.submit, textAlign: TextAlign.center),
    );
    if (MediaQuery.textScalerOf(context).scale(15) > 20) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [submit, skip],
      );
    }
    return Row(
      children: [
        skip,
        const SizedBox(width: AppSpacing.md),
        Expanded(child: submit),
      ],
    );
  }
}
