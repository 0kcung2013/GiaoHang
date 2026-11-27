import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';

import '../../address_picker_strings.dart';
import '../../controllers/address_picker_controller.dart';

const addressPickerTabsKey = Key('address-picker-tabs');

class AddressPickerTabs extends StatelessWidget {
  const AddressPickerTabs({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final AddressPickerTab value;
  final ValueChanged<AddressPickerTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: addressPickerTabsKey,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: SoftMinimalismColors.tint,
        borderRadius: AppRadius.lg,
        border: Border.all(color: SoftMinimalismColors.outline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: AddressPickerTab.values
              .map((tab) {
                final selected = tab == value;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: _label(tab),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onChanged(tab),
                        borderRadius: AppRadius.md,
                        child: AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : AppDuration.fast,
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? SoftMinimalismColors.ink
                                : Colors.transparent,
                            borderRadius: AppRadius.md,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _icon(tab),
                                size: 18,
                                color: selected
                                    ? SoftMinimalismColors.surface
                                    : SoftMinimalismColors.muted,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  _label(tab),
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: selected
                                        ? SoftMinimalismColors.surface
                                        : SoftMinimalismColors.muted,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              })
              .toList(growable: false),
        ),
      ),
    );
  }

  String _label(AddressPickerTab tab) => switch (tab) {
    AddressPickerTab.map => AddressPickerStrings.mapTab,
    AddressPickerTab.saved => AddressPickerStrings.savedTab,
    AddressPickerTab.recent => AddressPickerStrings.recentTab,
  };

  IconData _icon(AddressPickerTab tab) => switch (tab) {
    AddressPickerTab.map => Icons.map_rounded,
    AddressPickerTab.saved => Icons.bookmark_rounded,
    AddressPickerTab.recent => Icons.history_rounded,
  };
}
