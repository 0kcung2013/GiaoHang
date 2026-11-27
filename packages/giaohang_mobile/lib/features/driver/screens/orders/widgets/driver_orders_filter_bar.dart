import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_order_filter.dart';

class DriverOrdersFilterBar extends StatelessWidget {
  const DriverOrdersFilterBar({
    super.key,
    required this.selectedFilter,
    required this.onChanged,
    required this.counts,
    this.filters = DriverOrderFilter.values,
  });
  final DriverOrderFilter selectedFilter;
  final ValueChanged<DriverOrderFilter> onChanged;
  final Map<DriverOrderFilter, int> counts;
  final List<DriverOrderFilter> filters;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: const BoxDecoration(
      color: DriverStitchStyle.tint,
      borderRadius: DriverStitchStyle.cardRadius,
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final filter in filters)
            Expanded(
              child: Semantics(
                button: true,
                selected: selectedFilter == filter,
                child: Material(
                  color: selectedFilter == filter
                      ? DriverColors.bgCard
                      : Colors.transparent,
                  borderRadius: DriverStitchStyle.cardRadius,
                  child: InkWell(
                    onTap: () => onChanged(filter),
                    borderRadius: DriverStitchStyle.cardRadius,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        child: Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              Text(
                                filter.label,
                                textAlign: TextAlign.center,
                                style: DriverStitchStyle.value.copyWith(
                                  color: selectedFilter == filter
                                      ? DriverStitchStyle.accentInk
                                      : DriverStitchStyle.secondary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: DriverStitchStyle.tintLow,
                                  borderRadius: DriverRadius.full,
                                ),
                                child: Text(
                                  '${counts[filter] ?? 0}',
                                  style: DriverStitchStyle.caption,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
