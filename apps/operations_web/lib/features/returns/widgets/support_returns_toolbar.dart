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
  Widget build(BuildContext context) {
    final activeCount = records.where(SupportReturnScope.active.includes).length;
    final disputeCount =
        records.where(SupportReturnScope.disputes.includes).length;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SupportWorkColors.panel,
        border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: SupportWorkColors.cyanSoft,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.cyanBorder),
                  ),
                  child: const Icon(
                    Icons.assignment_return_outlined,
                    size: 18,
                    color: SupportWorkColors.cyan,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        SupportReturnsStrings.title,
                        style: SupportWorkText.sans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${records.length} hồ sơ · $activeCount đang hoàn'
                        '${disputeCount > 0 ? ' · $disputeCount tranh chấp' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          fontSize: 12,
                          color: disputeCount > 0
                              ? SupportWorkColors.warning
                              : SupportWorkColors.textMuted,
                          fontWeight: disputeCount > 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: loading ? null : onRefresh,
                  tooltip: SupportReturnsStrings.refresh,
                  style: IconButton.styleFrom(
                    backgroundColor: SupportWorkColors.bgPage,
                    side: const BorderSide(color: SupportWorkColors.border),
                    shape: const RoundedRectangleBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                    ),
                  ),
                  color: SupportWorkColors.textSecondary,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            TextField(
              key: const Key('support-return-search'),
              controller: search,
              onChanged: onSearch,
              style: SupportWorkText.sans(
                fontSize: 13,
                color: SupportWorkColors.text,
              ),
              decoration: InputDecoration(
                hintText: SupportReturnsStrings.search,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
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
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in SupportReturnScope.values)
                  _buildScopeChip(item),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScopeChip(SupportReturnScope item) {
    final count = records.where(item.includes).length;
    final selected = scope == item;
    final isDisputes = item == SupportReturnScope.disputes;
    final hasAlert = isDisputes && count > 0;
    final foreground = selected
        ? (isDisputes ? SupportWorkColors.warning : SupportWorkColors.cyan)
        : (hasAlert
            ? SupportWorkColors.warning
            : SupportWorkColors.textSecondary);
    final background = selected
        ? (isDisputes
            ? SupportWorkColors.warningSoft
            : SupportWorkColors.cyanSoft)
        : SupportWorkColors.bgPage;
    final borderColor = selected
        ? (isDisputes
            ? SupportWorkColors.warningBorder
            : SupportWorkColors.cyanBorder)
        : (hasAlert
            ? SupportWorkColors.warningBorder
            : SupportWorkColors.border);

    return ChoiceChip(
      key: ValueKey('return-filter-${item.name}'),
      label: Text('${item.label} ($count)'),
      selected: selected,
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      backgroundColor: background,
      selectedColor: background,
      side: BorderSide(color: borderColor),
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.pillBorder,
      ),
      onSelected: (_) => onScope(item),
      labelStyle: SupportWorkText.sans(
        fontSize: 12,
        fontWeight: selected || hasAlert ? FontWeight.w700 : FontWeight.w500,
        color: foreground,
      ),
    );
  }
}
