import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_returns_strings.dart';
import '../models/support_return_record.dart';

class SupportReturnsToolbar extends StatelessWidget {
  const SupportReturnsToolbar({
    required this.records,
    required this.search,
    required this.scope,
    required this.loading,
    required this.onSearch,
    required this.onScope,
    required this.onRefresh,
    super.key,
  });
  final List<SupportReturnRecord> records;
  final TextEditingController search;
  final SupportReturnScope scope;
  final bool loading;
  final ValueChanged<String> onSearch;
  final ValueChanged<SupportReturnScope> onScope;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.assignment_return_outlined,
              color: ReviewHudColors.cyan,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                SupportReturnsStrings.title,
                style: AppTextStyles.headingMedium.copyWith(
                  color: ReviewHudColors.text,
                ),
              ),
            ),
            IconButton(
              onPressed: loading ? null : onRefresh,
              tooltip: SupportReturnsStrings.refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('support-return-search'),
          controller: search,
          onChanged: onSearch,
          decoration: InputDecoration(
            labelText: SupportReturnsStrings.search,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: SupportReturnsStrings.clearSearch,
                    onPressed: () {
                      search.clear();
                      onSearch('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final item in SupportReturnScope.values)
              ChoiceChip(
                key: ValueKey('return-filter-${item.name}'),
                label: Text(
                  '${item.label} (${records.where(item.includes).length})',
                ),
                selected: scope == item,
                side: const BorderSide(color: ReviewHudColors.border),
                onSelected: (_) => onScope(item),
                selectedColor: item == SupportReturnScope.disputes
                    ? ReviewHudColors.amber.withValues(alpha: .2)
                    : ReviewHudColors.surfaceHover,
                labelStyle: TextStyle(
                  color: item == SupportReturnScope.disputes
                      ? ReviewHudColors.amber
                      : ReviewHudColors.text,
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
