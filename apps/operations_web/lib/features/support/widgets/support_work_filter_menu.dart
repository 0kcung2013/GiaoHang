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
    this.iconAssetFor,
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
  final String? Function(T)? iconAssetFor;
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabStrip = Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              color: SupportWorkColors.panelElevated,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: SupportWorkColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _CategoryChip<T>(
                    chipKey: itemKeyBuilder?.call(items[i]),
                    label: labelFor(items[i]),
                    icon: iconFor?.call(items[i]),
                    assetPath: iconAssetFor?.call(items[i]),
                    count: counts[items[i]] ?? 0,
                    selected: items[i] == selected,
                    isAll: i == 0,
                    onTap: () => onSelected(items[i]),
                  ),
                ],
              ],
            ),
          );

          final titleWidget = title == null
              ? null
              : Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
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

          // Trên desktop (>= 900px): 1 thanh header rộng rãi, nổi bật, cuộn ngang mượt nếu nhiều danh mục.
          final singleHeaderRow = constraints.maxWidth >= 900;
          if (singleHeaderRow) {
            return Row(
              children: [
                if (titleWidget != null) ...[
                  titleWidget,
                  Container(
                    width: 1,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: SupportWorkColors.borderStrong,
                  ),
                ],
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: tabStrip,
                  ),
                ),
                if (actionsRow != null) ...[
                  const SizedBox(width: 10),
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
                const SizedBox(height: 10),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: tabStrip,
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
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onPressed,
          hoverColor: SupportWorkColors.cyanSoft,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            height: 38,
            width: hasLabel ? null : 38,
            padding: hasLabel
                ? const EdgeInsets.symmetric(horizontal: 12)
                : EdgeInsets.zero,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: SupportWorkColors.borderStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: enabled
                      ? SupportWorkColors.textSecondary
                      : SupportWorkColors.textMuted,
                ),
                if (hasLabel) ...[
                  const SizedBox(width: 7),
                  Text(
                    label!,
                    style: SupportWorkText.sans(
                      fontSize: 13,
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

class _CategoryChip<T> extends StatefulWidget {
  const _CategoryChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.isAll,
    required this.onTap,
    this.icon,
    this.assetPath,
    this.chipKey,
  });

  final Key? chipKey;
  final String label;
  final IconData? icon;
  final String? assetPath;
  final int count;
  final bool selected;
  final bool isAll;
  final VoidCallback onTap;

  @override
  State<_CategoryChip<T>> createState() => _CategoryChipState<T>();
}

class _CategoryChipState<T> extends State<_CategoryChip<T>> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final hasItems = widget.count > 0;
    final lively = widget.selected || _hovered || hasItems || widget.isAll;
    final fg = widget.selected
        ? SupportWorkColors.text
        : hasItems || widget.isAll
        ? SupportWorkColors.text
        : SupportWorkColors.textSecondary;

    final badgeBg = widget.selected
        ? SupportWorkColors.cyan
        : hasItems
        ? SupportWorkColors.cyanSoft
        : SupportWorkColors.panel;
    final badgeFg = widget.selected
        ? Colors.white
        : hasItems
        ? SupportWorkColors.cyan
        : SupportWorkColors.textSecondary;
    final badgeBorder = widget.selected
        ? SupportWorkColors.cyan
        : hasItems
        ? SupportWorkColors.cyanBorder
        : SupportWorkColors.border;

    final fallbackColor = widget.selected
        ? SupportWorkColors.cyan
        : hasItems || widget.isAll
        ? SupportWorkColors.textSecondary
        : SupportWorkColors.textMuted;

    return Semantics(
      selected: widget.selected,
      button: true,
      child: Material(
        key: widget.chipKey,
        color: widget.selected
            ? SupportWorkColors.panel
            : _hovered
            ? SupportWorkColors.panel.withValues(alpha: 0.78)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8.5),
        elevation: widget.selected ? 1.2 : 0,
        shadowColor: const Color(0x220F172A),
        child: InkWell(
          onTap: widget.onTap,
          onHover: (v) => setState(() => _hovered = v),
          onFocusChange: (v) => setState(() => _focused = v),
          borderRadius: BorderRadius.circular(8.5),
          hoverColor: SupportWorkColors.panel.withValues(alpha: 0.72),
          child: AnimatedContainer(
            duration: supportWorkMotion(context, 150),
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.5),
              border: Border.all(
                color: _focused
                    ? SupportWorkColors.cyan
                    : widget.selected
                    ? SupportWorkColors.cyan
                    : _hovered
                    ? SupportWorkColors.borderStrong
                    : Colors.transparent,
                width: widget.selected || _focused ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.assetPath != null || widget.icon != null) ...[
                  AnimatedScale(
                    scale: _hovered
                        ? 1.12
                        : widget.selected
                        ? 1.06
                        : 0.98,
                    duration: supportWorkMotion(context, 160),
                    curve: Curves.easeOutBack,
                    child: AnimatedOpacity(
                      opacity: lively ? 1.0 : 0.85,
                      duration: supportWorkMotion(context, 140),
                      child: widget.assetPath != null
                          ? Image.asset(
                              widget.assetPath!,
                              width: 24,
                              height: 24,
                              filterQuality: FilterQuality.medium,
                              errorBuilder: (_, _, _) => widget.icon == null
                                  ? const SizedBox(width: 20, height: 20)
                                  : Icon(
                                      widget.icon,
                                      size: 18,
                                      color: fallbackColor,
                                    ),
                            )
                          : Icon(
                              widget.icon,
                              size: 18,
                              color: fallbackColor,
                            ),
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                Text(
                  widget.label,
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: widget.selected
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: fg,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  height: 22,
                  constraints: const BoxConstraints(minWidth: 23),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: SupportWorkRadius.pillBorder,
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Text(
                    '${widget.count}',
                    style: SupportWorkText.mono(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                      height: 1.0,
                    ),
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
