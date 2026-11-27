import 'package:flutter/material.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../destination_picker_screen.dart';
import '../dispatch_preferences.dart';
import '../dispatch_preferences_strings.dart';
import 'destination_route_map.dart';
import 'destination_usage_notice.dart';
import 'dispatch_mode_selector.dart';
import 'dispatch_selection_field.dart';
import 'operating_area_fields.dart';

class DispatchModeForm extends StatelessWidget {
  const DispatchModeForm({
    super.key,
    required this.userId,
    required this.mode,
    required this.enabled,
    required this.areaId,
    required this.onAreaChanged,
    required this.deliveryLimit,
    required this.onLimitChanged,
    required this.destination,
    required this.origin,
    required this.onPickDestination,
    required this.expired,
  });
  final String userId;
  final DispatchMode mode;
  final bool enabled;
  final String? areaId;
  final ValueChanged<String?> onAreaChanged;
  final int? deliveryLimit;
  final ValueChanged<int?> onLimitChanged;
  final DispatchDestination? destination;
  final LatLng? origin;
  final VoidCallback onPickDestination;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final title = switch (mode) {
      DispatchMode.nearby => DispatchPreferencesStrings.nearbyTitle,
      DispatchMode.area => DispatchPreferencesStrings.areaTitle,
      DispatchMode.destination => DispatchPreferencesStrings.destinationTitle,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        border: Border.all(color: DriverColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: DriverColors.accentLight,
                borderRadius: DriverRadius.md,
              ),
              child: Icon(
                dispatchModeIcon(mode),
                color: DriverColors.accent,
                size: 26,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTextStyles.headingMedium.copyWith(
                color: DriverColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (mode == DispatchMode.nearby) ...[
              Text(
                DispatchPreferencesStrings.deliveryRange,
                style: AppTextStyles.labelMedium.copyWith(
                  color: DriverColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final option in <int?, String>{
                    5000: DispatchPreferencesStrings.underFive,
                    10000: DispatchPreferencesStrings.underTen,
                    null: DispatchPreferencesStrings.unlimited,
                  }.entries)
                    ChoiceChip(
                      label: Text(option.value),
                      selected: deliveryLimit == option.key,
                      onSelected: !enabled
                          ? null
                          : (_) => onLimitChanged(option.key),
                      labelStyle: AppTextStyles.labelMedium.copyWith(
                        color: DriverColors.textPrimary,
                      ),
                      backgroundColor: DriverColors.bgLight,
                      selectedColor: DriverColors.accentLight,
                      side: BorderSide(
                        color: deliveryLimit == option.key
                            ? DriverColors.accent
                            : DriverColors.border,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: DriverRadius.md,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.md,
                      ),
                    ),
                ],
              ),
            ],
            if (mode == DispatchMode.area)
              OperatingAreaFields(
                areaId: areaId,
                onChanged: onAreaChanged,
                enabled: enabled,
              ),
            if (mode == DispatchMode.destination) ...[
              DestinationUsageNotice(userId: userId),
              const SizedBox(height: AppSpacing.lg),
              DispatchSelectionField(
                label: DispatchPreferencesStrings.destinationField,
                icon: Icons.location_on_rounded,
                value:
                    destination?.label ??
                    DispatchPreferencesStrings.destinationPlaceholder,
                placeholder: destination == null,
                onTap: enabled ? onPickDestination : null,
              ),
              if (destination != null && origin != null) ...[
                const SizedBox(height: AppSpacing.lg),
                DestinationRouteMap(
                  origin: origin,
                  destination: destination!.point,
                  height: 220,
                ),
              ],
              if (expired) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  DispatchPreferencesStrings.expired,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.error,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
