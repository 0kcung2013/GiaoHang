import 'package:flutter/material.dart';
import 'driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

class DriverTabSelector<T> extends StatelessWidget {
  const DriverTabSelector({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.counts = const {},
  });

  final Map<T, String> labels;
  final T selected;
  final ValueChanged<T> onChanged;
  final Map<T, int> counts;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        border: Border.all(color: DriverColors.border),
        borderRadius: DriverRadius.lg,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: tab, value: label) in labels.entries)
              Expanded(
                child: _TabOption(
                  label: label,
                  count: counts[tab],
                  selected: tab == selected,
                  onTap: () => onChanged(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabOption extends StatelessWidget {
  const _TabOption({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? DriverColors.primary
        : DriverColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? label : '$label, $count đơn',
      child: Material(
        color: selected ? DriverColors.accentLight : DriverColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: DriverRadius.md,
          side: selected
              ? BorderSide(color: DriverColors.accent.withValues(alpha: 0.35))
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: DriverRadius.md,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.xl5),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: Center(
                child: ExcludeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: foreground,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          letterSpacing: 0,
                        ),
                      ),
                      if (count case final count?)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: selected
                                ? DriverColors.bgCard
                                : DriverColors.bgLight,
                            borderRadius: DriverRadius.full,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Text(
                              '$count',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: foreground,
                                letterSpacing: 0,
                              ),
                            ),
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
    );
  }
}
