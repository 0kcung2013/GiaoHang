import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/models/review_model.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../review_strings.dart';
import 'review_star.dart';

class ReviewChoices extends StatelessWidget {
  const ReviewChoices({
    super.key,
    required this.rating,
    required this.tags,
    required this.options,
    required this.enabled,
    required this.onRating,
    required this.onTag,
  });

  final int rating;
  final Set<String> tags;
  final List<ReviewTagOption> options;
  final bool enabled;
  final ValueChanged<int> onRating;
  final void Function(String, bool) onTag;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 310),
            child: Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  Expanded(
                    child: Semantics(
                      selected: rating == star,
                      child: IconButton(
                        tooltip: ReviewStrings.stars(star),
                        iconSize: 42,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 52,
                        ),
                        onPressed: enabled ? () => onRating(star) : null,
                        icon: AnimatedScale(
                          scale: rating == star ? 1.1 : 1,
                          curve: AppCurve.decelerate,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : AppDuration.fast,
                          child: ReviewStar(size: 42, filled: star <= rating),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          liveRegion: true,
          child: Text(
            ReviewStrings.ratingLabels[rating],
            textAlign: TextAlign.center,
            style: AppTextStyles.labelLarge.copyWith(
              color: rating == 0
                  ? SoftMinimalismColors.muted
                  : SoftMinimalismColors.accentInk,
              fontWeight: rating == 0 ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          ReviewStrings.quickFeedback,
          style: AppTextStyles.labelLarge.copyWith(
            color: style.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final single =
                constraints.maxWidth < 270 ||
                MediaQuery.textScalerOf(context).scale(13) > 16;
            final width = single
                ? constraints.maxWidth
                : (constraints.maxWidth - AppSpacing.sm) / 2;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final option in options)
                  SizedBox(
                    width: width,
                    child: _ReviewTag(
                      option: option,
                      selected: tags.contains(option.id),
                      enabled: enabled,
                      onChanged: onTag,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ReviewTag extends StatelessWidget {
  const _ReviewTag({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final ReviewTagOption option;
  final bool selected;
  final bool enabled;
  final void Function(String, bool) onChanged;

  IconData get _icon => switch (option.id) {
    'on_time' => Icons.schedule_rounded,
    'friendly' || 'polite' => Icons.sentiment_satisfied_alt_rounded,
    'careful' => Icons.inventory_2_outlined,
    'easy_contact' => Icons.phone_in_talk_outlined,
    'a_bit_late' => Icons.more_time_rounded,
    'bad_attitude' => Icons.sentiment_dissatisfied_rounded,
    'easy_find' => Icons.travel_explore_rounded,
    'clear_address' => Icons.location_on_outlined,
    'no_answer' => Icons.phone_disabled_rounded,
    'wrong_address' => Icons.wrong_location_outlined,
    _ => Icons.chat_bubble_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: selected
            ? SoftMinimalismColors.accentTint
            : SoftMinimalismColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lg,
          side: BorderSide(
            color: selected ? style.accent : SoftMinimalismColors.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: enabled ? () => onChanged(option.id, !selected) : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : _icon,
                  size: 18,
                  color: selected
                      ? SoftMinimalismColors.accentInk
                      : SoftMinimalismColors.muted,
                ),
                SizedBox(
                  width: MediaQuery.sizeOf(context).width < 360
                      ? AppSpacing.xs
                      : AppSpacing.sm,
                ),
                Expanded(
                  child: Text(
                    option.label,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontSize: MediaQuery.sizeOf(context).width < 360
                          ? 12
                          : 13,
                      height: 1.3,
                      letterSpacing: 0,
                      color: selected
                          ? SoftMinimalismColors.accentInk
                          : style.primary,
                    ),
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
