import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../customer/screens/create_order/utils/address_search_result.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import '../dispatch_preferences_strings.dart';
import 'dispatch_field_decoration.dart';

class DestinationPickerSearchField extends StatelessWidget {
  const DestinationPickerSearchField({
    super.key,
    required this.controller,
    required this.loading,
    required this.onSearch,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool loading;
  final VoidCallback onSearch;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenH,
          AppSpacing.xs,
          AppSpacing.screenH,
          AppSpacing.md,
        ),
        child: TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
          onChanged: onChanged,
          style: AppTextStyles.bodyMedium,
          decoration: dispatchFieldDecoration(
            DispatchPreferencesStrings.search,
            suffixIcon: IconButton(
              tooltip: DispatchPreferencesStrings.searchAction,
              onPressed: loading ? null : onSearch,
              icon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
      ),
    ),
  );
}

class DestinationPickerSearchResults extends StatelessWidget {
  const DestinationPickerSearchResults({
    super.key,
    required this.results,
    required this.error,
    required this.onSelect,
  });

  final List<AddressSearchResult> results;
  final String? error;
  final ValueChanged<AddressSearchResult> onSelect;

  @override
  Widget build(BuildContext context) => Material(
    color: DriverColors.bgCard,
    elevation: 4,
    borderRadius: DriverRadius.md,
    clipBehavior: Clip.antiAlias,
    child: ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      shrinkWrap: true,
      children: [
        if (error case final message?)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Semantics(
              liveRegion: true,
              child: Text(message, style: AppTextStyles.bodyMedium),
            ),
          ),
        for (final result in results)
          ListTile(
            leading: const Icon(
              Icons.location_on_outlined,
              color: DriverColors.accentInk,
            ),
            title: Text(result.displayAddress, style: AppTextStyles.bodyMedium),
            onTap: () => onSelect(result),
          ),
      ],
    ),
  );
}
