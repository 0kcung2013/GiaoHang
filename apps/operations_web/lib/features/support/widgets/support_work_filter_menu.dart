import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'support_work_theme.dart';

class SupportWorkFilterMenu<T> extends StatelessWidget {
  const SupportWorkFilterMenu({
    required this.items,
    required this.selected,
    required this.onSelected,
    required this.labelFor,
    required this.counts,
    super.key,
  });

  final List<T> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelFor;
  final Map<T, int> counts;

  @override
  Widget build(BuildContext context) {
    final active = selected != items.first;
    return PopupMenuButton<T>(
      tooltip: 'Lọc thêm',
      initialValue: selected,
      onSelected: onSelected,
      color: SupportWorkColors.panel,
      offset: const Offset(0, 36),
      itemBuilder: (_) => [
        for (final item in items)
          PopupMenuItem<T>(
            value: item,
            height: 38,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${labelFor(item)} · ${counts[item] ?? 0}',
                    style: SupportWorkText.sans(
                      fontSize: 13,
                      color: item == selected
                          ? SupportWorkColors.cyan
                          : SupportWorkColors.text,
                      fontWeight: item == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (item == selected) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    CupertinoIcons.checkmark,
                    size: 13,
                    color: SupportWorkColors.cyan,
                  ),
                ],
              ],
            ),
          ),
      ],
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? SupportWorkColors.cyanSoft
              : SupportWorkColors.panelElevated,
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(
            color: active
                ? SupportWorkColors.cyanBorder
                : SupportWorkColors.border,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              CupertinoIcons.slider_horizontal_3,
              size: 15.5,
              color: active
                  ? SupportWorkColors.cyan
                  : SupportWorkColors.textSecondary,
            ),
            if (active)
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: SupportWorkColors.cyan,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Thanh tiêu đề + danh mục trực tiếp phía trên workspace (không dùng dropdown).
class SupportWorkCategoryBar<T> extends StatelessWidget {
  const SupportWorkCategoryBar({
    required this.items,
    required this.selected,
    required this.onSelected,
    required this.labelFor,
    required this.counts,
    this.iconFor,
    this.itemKeyBuilder,
    this.title,
    this.actions = const [],
    super.key,
  });

  final List<T> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelFor;
  final Map<T, int> counts;
  final IconData Function(T)? iconFor;
  final Key Function(T)? itemKeyBuilder;
  final String? title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: SupportWorkColors.panel,
        border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chips = [
            for (final item in items)
              _CategoryChip<T>(
                chipKey: itemKeyBuilder?.call(item),
                label: labelFor(item),
                icon: iconFor?.call(item),
                count: counts[item] ?? 0,
                selected: item == selected,
                isAll: item == items.first,
                onTap: () => onSelected(item),
              ),
          ];
          final titleWidget = title == null
              ? null
              : Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  ),
                );
          final actionsRow = actions.isEmpty
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      actions[i],
                    ],
                  ],
                );

          // Trên desktop (>= 900px): gom gọn thành 1 thanh header duy nhất 52px.
          final singleHeaderRow = constraints.maxWidth >= 900;
          if (singleHeaderRow) {
            return Row(
              children: [
                if (titleWidget != null) ...[
                  titleWidget,
                  Container(
                    width: 1,
                    height: 18,
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    color: SupportWorkColors.border,
                  ),
                ],
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < chips.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          chips[i],
                        ],
                      ],
                    ),
                  ),
                ),
                if (actionsRow != null) ...[
                  const SizedBox(width: 12),
                  actionsRow,
                ],
              ],
            );
          }

          // Màn hẹp (< 900px): hàng 1 tiêu đề + nút, hàng 2 dải danh mục cuộn ngang 1 dòng.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (titleWidget != null || actionsRow != null) ...[
                Row(
                  children: [
                    if (titleWidget != null) Expanded(child: titleWidget),
                    if (titleWidget == null) const Spacer(),
                    ?actionsRow,
                  ],
                ),
                const SizedBox(height: 8),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < chips.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      chips[i],
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class SupportWorkHeaderAction extends StatelessWidget {
  const SupportWorkHeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.label,
    this.buttonKey,
    super.key,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final String? label;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final hasLabel = label != null && label!.isNotEmpty;
    return Tooltip(
      message: tooltip,
      child: Material(
        key: buttonKey,
        color: SupportWorkColors.panelElevated,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: onPressed,
          hoverColor: SupportWorkColors.cyanSoft,
          borderRadius: SupportWorkRadius.controlBorder,
          child: Container(
            height: 32,
            width: hasLabel ? null : 32,
            padding: hasLabel
                ? const EdgeInsets.symmetric(horizontal: 10)
                : EdgeInsets.zero,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 14.5,
                  color: enabled
                      ? SupportWorkColors.textSecondary
                      : SupportWorkColors.textMuted,
                ),
                if (hasLabel) ...[
                  const SizedBox(width: 6),
                  Text(
                    label!,
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: enabled
                          ? SupportWorkColors.text
                          : SupportWorkColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip<T> extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.isAll,
    required this.onTap,
    this.icon,
    this.chipKey,
  });

  final Key? chipKey;
  final String label;
  final IconData? icon;
  final int count;
  final bool selected;
  final bool isAll;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = !selected && count == 0 && !isAll;
    final fg = selected
        ? SupportWorkColors.cyan
        : muted
        ? SupportWorkColors.textMuted
        : SupportWorkColors.text;
    final countColor = selected
        ? SupportWorkColors.cyan
        : muted
        ? SupportWorkColors.textMuted
        : SupportWorkColors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        key: chipKey,
        color: selected
            ? SupportWorkColors.cyanSoft
            : muted
            ? SupportWorkColors.bgPage
            : SupportWorkColors.panelElevated,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          hoverColor: SupportWorkColors.cyanSoft,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: selected
                    ? SupportWorkColors.cyanBorder
                    : SupportWorkColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 13.5,
                    color: selected
                        ? SupportWorkColors.cyan
                        : muted
                        ? SupportWorkColors.textMuted
                        : SupportWorkColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: label,
                        style: SupportWorkText.sans(
                          fontSize: 12.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: fg,
                        ),
                      ),
                      TextSpan(
                        text: '  $count',
                        style: SupportWorkText.mono(
                          fontSize: 11.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: countColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
