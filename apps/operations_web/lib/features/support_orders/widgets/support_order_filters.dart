import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_lookup_rows.dart';
import '../models/support_order.dart';

class SupportOrderFilters extends StatelessWidget {
  const SupportOrderFilters({
    required this.searchController,
    required this.scope,
    required this.onSearchChanged,
    required this.onScopeChanged,
    required this.onClearSearch,
    super.key,
  });

  final TextEditingController searchController;
  final SupportOrderScope scope;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<SupportOrderScope> onScopeChanged;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        SizedBox(
          width: constraints.maxWidth < 380 ? constraints.maxWidth : 310,
          child: TextField(
            key: const Key('support-order-search'),
            controller: searchController,
            onChanged: onSearchChanged,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'Tìm mã đơn',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Xóa mã đơn',
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        SupportCompactFilter<SupportOrderScope>(
          key: const Key('support-order-scope'),
          tooltip: 'Lọc trạng thái',
          value: scope,
          optionKeyPrefix: 'support-order-scope',
          onSelected: onScopeChanged,
          choices: {
            for (final value in SupportOrderScope.values) value: value.label,
          },
        ),
      ],
    ),
  );
}
