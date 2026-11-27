import 'package:flutter/material.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../dispatch_preferences.dart';
import '../dispatch_preferences_strings.dart';

String dispatchModeLabel(DispatchMode mode) => switch (mode) {
  DispatchMode.nearby => DispatchPreferencesStrings.nearby,
  DispatchMode.area => DispatchPreferencesStrings.area,
  DispatchMode.destination => DispatchPreferencesStrings.destination,
};
IconData dispatchModeIcon(DispatchMode mode) => switch (mode) {
  DispatchMode.nearby => Icons.radar_rounded,
  DispatchMode.area => Icons.map_rounded,
  DispatchMode.destination => Icons.near_me_rounded,
};

class DispatchModeSelector extends StatelessWidget {
  const DispatchModeSelector({
    super.key,
    required this.mode,
    required this.onChanged,
  });
  final DispatchMode mode;
  final ValueChanged<DispatchMode>? onChanged;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
        color: DriverColors.bgWarm,
        borderRadius: DriverRadius.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final value in DispatchMode.values) ...[
            if (value != DispatchMode.nearby)
              const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Semantics(
                button: true,
                selected: mode == value,
                child: Material(
                  color: mode == value
                      ? DriverColors.bgCard
                      : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: DriverRadius.lg,
                    side: BorderSide(
                      color: mode == value
                          ? DriverColors.accentInk
                          : DriverColors.border,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onChanged == null ? null : () => onChanged!(value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.lg,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            dispatchModeIcon(value),
                            color: mode == value
                                ? DriverColors.accentInk
                                : DriverColors.textSecondary,
                            size: 26,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            dispatchModeLabel(value),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: DriverColors.textPrimary,
                              fontWeight: mode == value
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
