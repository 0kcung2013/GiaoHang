import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../support_review_labels.dart';

class ReviewQueueHeader extends StatelessWidget {
  const ReviewQueueHeader({
    required this.scope,
    required this.scopes,
    required this.rating,
    required this.category,
    required this.searchField,
    required this.hasActiveFilters,
    required this.onScopeSelected,
    required this.onRatingToggled,
    required this.onCategoryToggled,
    required this.onRefresh,
    required this.onClearFilters,
    required this.advancedFilters,
    super.key,
  });

  final String scope;
  final Map<String, int> scopes;
  final int? rating;
  final String? category;
  final Widget searchField;
  final bool hasActiveFilters;
  final ValueChanged<String> onScopeSelected;
  final ValueChanged<int?> onRatingToggled;
  final ValueChanged<String?> onCategoryToggled;
  final VoidCallback onRefresh;
  final VoidCallback onClearFilters;
  final List<Widget> advancedFilters;

  @override
  Widget build(BuildContext context) {
    final activeCount = scopes['active'] ?? 0;
    final trackingCount = scopes['mine'] ?? 0;
    final closedCount = scopes['closed'] ?? 0;

    return Container(
      color: SupportWorkColors.panel,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  reviewTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 15.5,
                    color: SupportWorkColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                label: '$activeCount đơn cần xử lý',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: SupportWorkColors.cyanSoft,
                    borderRadius: SupportWorkRadius.pillBorder,
                    border: Border.all(color: SupportWorkColors.cyanBorder),
                  ),
                  child: Text(
                    '$activeCount',
                    style: SupportWorkText.mono(
                      fontSize: 11.5,
                      color: SupportWorkColors.cyan,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                key: const Key('support-review-scope'),
                tooltip: 'Nhóm hồ sơ',
                initialValue: scope,
                onSelected: onScopeSelected,
                itemBuilder: (_) => [
                  for (final entry in reviewScopes.entries)
                    PopupMenuItem<String>(
                      value: entry.key,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.value,
                              style: SupportWorkText.sans(
                                fontSize: 13,
                                fontWeight: entry.key == scope
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: entry.key == scope
                                    ? SupportWorkColors.cyan
                                    : SupportWorkColors.text,
                              ),
                            ),
                          ),
                          if (scopes.containsKey(entry.key))
                            Text(
                              '${scopes[entry.key]}',
                              style: SupportWorkText.mono(
                                fontSize: 11.5,
                                color: SupportWorkColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: scope == 'appeals' || scope == 'new'
                        ? SupportWorkColors.cyan
                        : SupportWorkColors.textMuted,
                  ),
                ),
              ),
              IconButton(
                onPressed: onRefresh,
                tooltip: 'Làm mới',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _UnderlineTab(
                    label: 'Cần xử lý ($activeCount)',
                    selected: scope == 'active',
                    onTap: () => onScopeSelected('active'),
                  ),
                  const SizedBox(width: 16),
                  _UnderlineTab(
                    label: 'Theo dõi ($trackingCount)',
                    selected: scope == 'mine',
                    onTap: () => onScopeSelected('mine'),
                  ),
                  const SizedBox(width: 16),
                  _UnderlineTab(
                    label: 'Đã đóng ($closedCount)',
                    selected: scope == 'closed',
                    onTap: () => onScopeSelected('closed'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          searchField,
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StarChip(
                label: '1★',
                selected: rating == 1,
                bg: SupportWorkColors.errorSoft,
                fg: SupportWorkColors.error,
                border: SupportWorkColors.errorBorder,
                onTap: () => onRatingToggled(rating == 1 ? null : 1),
              ),
              _StarChip(
                label: '2★',
                selected: rating == 2,
                bg: SupportWorkColors.warningSoft,
                fg: SupportWorkColors.warning,
                border: SupportWorkColors.warningBorder,
                onTap: () => onRatingToggled(rating == 2 ? null : 2),
              ),
              PopupMenuButton<String>(
                tooltip: 'Lọc theo lý do',
                onSelected: (value) =>
                    onCategoryToggled(value.isEmpty ? null : value),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: '', child: Text('Tất cả lý do')),
                  for (final entry in reviewCategories.entries)
                    PopupMenuItem(value: entry.key, child: Text(entry.value)),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: category != null
                        ? SupportWorkColors.cyanSoft
                        : SupportWorkColors.panelElevated,
                    borderRadius: SupportWorkRadius.pillBorder,
                    border: Border.all(
                      color: category != null
                          ? SupportWorkColors.cyanBorder
                          : SupportWorkColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        category == null
                            ? 'Lý do'
                            : (reviewCategories[category] ?? 'Lý do'),
                        style: SupportWorkText.sans(
                          fontSize: 11.5,
                          color: category != null
                              ? SupportWorkColors.cyan
                              : SupportWorkColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.expand_more_rounded,
                        size: 14,
                        color: category != null
                            ? SupportWorkColors.cyan
                            : SupportWorkColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              if (hasActiveFilters)
                InkWell(
                  borderRadius: SupportWorkRadius.pillBorder,
                  onTap: onClearFilters,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Text(
                      'Xóa lọc',
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        color: SupportWorkColors.cyan,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnderlineTab extends StatelessWidget {
  const _UnderlineTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? SupportWorkColors.cyan : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 12.5,
            color: selected
                ? SupportWorkColors.cyan
                : SupportWorkColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}

class _StarChip extends StatelessWidget {
  const _StarChip({
    required this.label,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.border,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color bg;
  final Color fg;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: bg,
      borderRadius: SupportWorkRadius.pillBorder,
      child: InkWell(
        borderRadius: SupportWorkRadius.pillBorder,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.pillBorder,
            border: Border.all(
              color: selected ? fg : border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Text(
            label,
            style: SupportWorkText.sans(
              fontSize: 11.5,
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ),
  );
}
