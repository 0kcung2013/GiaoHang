import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: SupportWorkColors.panel,
      border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SupportWorkIconBadge(
                icon: Icons.assignment_return_outlined,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  SupportReturnsStrings.title,
                  style: SupportWorkText.sans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
              IconButton(
                onPressed: loading ? null : onRefresh,
                tooltip: SupportReturnsStrings.refresh,
                color: SupportWorkColors.textSecondary,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('support-return-search'),
            controller: search,
            onChanged: onSearch,
            style: SupportWorkText.sans(
              fontSize: 13.5,
              color: SupportWorkColors.text,
            ),
            decoration: InputDecoration(
              labelText: SupportReturnsStrings.search,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: SupportWorkColors.textMuted,
              ),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: SupportReturnsStrings.clearSearch,
                      onPressed: () {
                        search.clear();
                        onSearch('');
                      },
                      color: SupportWorkColors.textSecondary,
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
                _buildScopeChip(item),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildScopeChip(SupportReturnScope item) {
    final selected = scope == item;
    final isDisputes = item == SupportReturnScope.disputes;
    final foreground = isDisputes
        ? SupportWorkColors.warning
        : (selected ? SupportWorkColors.cyan : SupportWorkColors.textSecondary);
    final borderColor = selected
        ? (isDisputes
              ? SupportWorkColors.warningBorder
              : SupportWorkColors.cyanBorder)
        : SupportWorkColors.border;
    return ChoiceChip(
      key: ValueKey('return-filter-${item.name}'),
      label: Text('${item.label} (${records.where(item.includes).length})'),
      selected: selected,
      showCheckmark: false,
      backgroundColor: SupportWorkColors.panel,
      selectedColor: isDisputes
          ? SupportWorkColors.warningSoft
          : SupportWorkColors.cyanSoft,
      side: BorderSide(color: borderColor),
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.controlBorder,
      ),
      onSelected: (_) => onScope(item),
      labelStyle: SupportWorkText.sans(
        fontSize: 12.5,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: foreground,
      ),
    );
  }
}
