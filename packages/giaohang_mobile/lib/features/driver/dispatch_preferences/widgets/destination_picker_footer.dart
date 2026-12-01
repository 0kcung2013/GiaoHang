import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../screens/widgets/driver_ui_tokens.dart';
import '../dispatch_preferences_strings.dart';

class DestinationPickerFooter extends StatelessWidget {
  const DestinationPickerFooter({
    super.key,
    required this.label,
    this.onConfirm,
  });

  final String? label;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: DriverColors.bgCard,
      border: Border(top: BorderSide(color: DriverColors.border)),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH,
            AppSpacing.md,
            AppSpacing.screenH,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: label == null
                          ? DriverColors.bgLight
                          : DriverColors.accentLight,
                      borderRadius: DriverRadius.full,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Icon(
                        label == null
                            ? Icons.location_on_outlined
                            : Icons.location_on_rounded,
                        size: 22,
                        color: label == null
                            ? DriverColors.textSecondary
                            : DriverColors.accentInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Semantics(
                      liveRegion: label != null,
                      child: Tooltip(
                        message: label ?? '',
                        child: Text(
                          label ?? DispatchPreferencesStrings.pickHint,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: label == null
                              ? AppTextStyles.bodyMedium.copyWith(
                                  color: DriverColors.textSecondary,
                                )
                              : AppTextStyles.labelLarge,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: DriverColors.accent,
                  foregroundColor: DriverColors.textOnAccent,
                  textStyle: AppTextStyles.labelLarge,
                  minimumSize: const Size.fromHeight(52),
                  shape: const RoundedRectangleBorder(
                    borderRadius: DriverRadius.full,
                  ),
                ),
                onPressed: onConfirm,
                child: const Text(
                  DispatchPreferencesStrings.confirmDestination,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
