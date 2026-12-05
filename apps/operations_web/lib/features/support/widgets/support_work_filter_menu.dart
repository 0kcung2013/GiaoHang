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
      ],
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? SupportWorkColors.cyanSoft : Colors.transparent,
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
            const Icon(
              CupertinoIcons.slider_horizontal_3,
              size: 15.5,
              color: SupportWorkColors.cyan,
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
