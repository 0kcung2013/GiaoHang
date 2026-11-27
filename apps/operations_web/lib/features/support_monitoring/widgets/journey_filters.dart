import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/journey_palette.dart';
import '../constants/journey_strings.dart';

class JourneyFilters extends StatelessWidget {
  const JourneyFilters({
    required this.controller,
    required this.onQuery,
    required this.days,
    required this.onDays,
    required this.onDateRange,
    this.rangeLabel,
    super.key,
  });
  final TextEditingController controller;
  final ValueChanged<String> onQuery;
  final int? days;
  final ValueChanged<int> onDays;
  final VoidCallback onDateRange;
  final String? rangeLabel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const Key('journey-search'),
        controller: controller,
        onChanged: onQuery,
        style: AppTextStyles.bodySmall.copyWith(color: JourneyPalette.ink),
        decoration: InputDecoration(
          isDense: true,
          hintText: JourneyStrings.search,
          hintStyle: AppTextStyles.bodySmall.copyWith(
            color: JourneyPalette.inkMuted,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 18,
            color: JourneyPalette.inkMuted,
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: JourneyStrings.clear,
                  onPressed: () {
                    controller.clear();
                    onQuery('');
                  },
                  icon: const Icon(Icons.close_rounded, size: 16),
                ),
          filled: true,
          fillColor: JourneyPalette.subtleBg,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 9,
          ),
          border: const OutlineInputBorder(
            borderRadius: AppRadius.sm,
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: AppRadius.sm,
            borderSide: BorderSide.none,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppRadius.sm,
            borderSide: BorderSide(color: JourneyPalette.accent, width: 1.5),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill('Hôm nay', days == 0, () => onDays(0)),
                _pill(JourneyStrings.last7, days == 7, () => onDays(7)),
                _pill(JourneyStrings.last14, days == 14, () => onDays(14)),
                if (rangeLabel != null)
                  _pill(rangeLabel!, days == null, onDateRange),
              ],
            ),
          ),
          Tooltip(
            message: JourneyStrings.dates,
            child: Material(
              color: days == null
                  ? JourneyPalette.accentSoft
                  : JourneyPalette.subtleBg,
              borderRadius: AppRadius.sm,
              child: InkWell(
                borderRadius: AppRadius.sm,
                onTap: onDateRange,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: days == null
                        ? JourneyPalette.accentDark
                        : JourneyPalette.inkSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _pill(String label, bool selected, VoidCallback onTap) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? JourneyPalette.accentSoft : JourneyPalette.subtleBg,
      borderRadius: AppRadius.full,
      child: InkWell(
        borderRadius: AppRadius.full,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11.5,
              letterSpacing: 0,
              color: selected
                  ? JourneyPalette.accentDark
                  : JourneyPalette.inkSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    ),
  );
}
