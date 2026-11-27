import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'support_ops_style.dart';

/// The lookup columns and values share the same responsive widths.
class SupportLookupColumn {
  const SupportLookupColumn(this.label, {this.flex = 1, this.numeric = false});

  final String label;
  final int flex;
  final bool numeric;
}

class SupportLookupHeader extends StatelessWidget {
  const SupportLookupHeader({required this.columns, super.key});
  final List<SupportLookupColumn> columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => !_useTable(context, constraints.maxWidth)
        ? const SizedBox.shrink()
        : Semantics(
            header: true,
            child: Container(
              decoration: const BoxDecoration(
                color: SupportOpsColors.subtleBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                border: Border(
                  top: BorderSide(color: SupportOpsColors.cardBorder),
                  left: BorderSide(color: SupportOpsColors.cardBorder),
                  right: BorderSide(color: SupportOpsColors.cardBorder),
                  bottom: BorderSide(color: SupportOpsColors.cardBorder),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 10,
              ),
              child: _Cells(
                columns: columns,
                children: [
                  for (final column in columns)
                    Text(
                      column.label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: SupportOpsColors.inkSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                ],
              ),
            ),
          ),
  );
}

class SupportLookupRow extends StatelessWidget {
  const SupportLookupRow({
    required this.columns,
    required this.cells,
    required this.onOpen,
    super.key,
  });

  final List<SupportLookupColumn> columns;
  final List<Widget> cells;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
    color: SupportOpsColors.cardBg,
    child: InkWell(
      hoverColor: SupportOpsColors.workspaceBg,
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        constraints: const BoxConstraints(minHeight: 52),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: SupportOpsColors.cardBorder),
            right: BorderSide(color: SupportOpsColors.cardBorder),
            bottom: BorderSide(color: SupportOpsColors.cardBorder),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) =>
              _useTable(context, constraints.maxWidth + 2 * AppSpacing.lg)
              ? _Cells(columns: columns, children: cells)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cells.first,
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: cells.skip(1).toList(),
                    ),
                  ],
                ),
        ),
      ),
    ),
  );
}

bool _useTable(BuildContext context, double width) =>
    width >= 720 * MediaQuery.textScalerOf(context).scale(1);

class _Cells extends StatelessWidget {
  const _Cells({required this.columns, required this.children});

  final List<SupportLookupColumn> columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, column) in columns.indexed) ...[
        if (index > 0) const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: column.flex,
          child: Align(
            alignment: column.numeric
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: children[index],
          ),
        ),
      ],
    ],
  );
}

class SupportLookupState extends StatelessWidget {
  const SupportLookupState(this.label, {this.onRetry, super.key});

  final String label;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: SupportOpsColors.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: SupportOpsColors.accentBorder),
            ),
            child: Icon(
              onRetry != null ? Icons.cloud_off_rounded : Icons.inbox_outlined,
              size: 22,
              color: SupportOpsColors.accentDark,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: SupportOpsColors.inkSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Thử lại'),
            ),
          ],
        ],
      ),
    ),
  );
}

class SupportCompactFilter<T> extends StatelessWidget {
  const SupportCompactFilter({
    required this.tooltip,
    required this.value,
    required this.choices,
    required this.onSelected,
    this.optionKeyPrefix,
    super.key,
  });

  final String tooltip;
  final T value;
  final Map<T, String> choices;
  final ValueChanged<T> onSelected;
  final String? optionKeyPrefix;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: tooltip,
    initialValue: value,
    onSelected: onSelected,
    itemBuilder: (_) => [
      for (final choice in choices.entries)
        PopupMenuItem<T>(
          key: optionKeyPrefix == null
              ? null
              : ValueKey(
                  '$optionKeyPrefix-${choice.key is Enum ? (choice.key as Enum).name : choice.key}',
                ),
          value: choice.key,
          child: Text(choice.value),
        ),
    ],
    child: Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: SupportOpsColors.cardBg,
        borderRadius: AppRadius.sm,
        border: Border.all(color: SupportOpsColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              choices[value] ?? tooltip,
              style: AppTextStyles.labelMedium.copyWith(
                color: SupportOpsColors.ink,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(
            Icons.expand_more_rounded,
            size: 18,
            color: SupportOpsColors.inkMuted,
          ),
        ],
      ),
    ),
  );
}
