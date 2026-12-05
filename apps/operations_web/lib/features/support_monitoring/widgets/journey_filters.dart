import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/journey_strings.dart';

class JourneyFilters extends StatefulWidget {
  const JourneyFilters({
    required this.controller,
    required this.onQuery,
    required this.days,
    required this.onDays,
    required this.onDateRange,
    this.rangeLabel,
    super.key,
  });
  final TextEditingController controller;
  final ValueChanged<String> onQuery;
  final int? days;
  final ValueChanged<int> onDays;
  final VoidCallback onDateRange;
  final String? rangeLabel;

  @override
  State<JourneyFilters> createState() => _JourneyFiltersState();
}

class _JourneyFiltersState extends State<JourneyFilters> {
  final _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted && _focused != _focus.hasFocus) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AnimatedContainer(
        duration: supportWorkMotion(context, 120),
        decoration: BoxDecoration(
          color: SupportWorkColors.bgPage,
          borderRadius: SupportWorkRadius.controlBorder,
          boxShadow: _focused
              ? const [
                  BoxShadow(color: SupportWorkColors.cyanGlow, blurRadius: 8),
                ]
              : null,
        ),
        child: TextField(
          key: const Key('journey-search'),
          focusNode: _focus,
          controller: widget.controller,
          onChanged: widget.onQuery,
          style: SupportWorkText.sans(
            fontSize: 13,
            color: SupportWorkColors.text,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: JourneyStrings.search,
            hintStyle: SupportWorkText.sans(
              fontSize: 12.5,
              color: SupportWorkColors.textMuted,
            ),
            prefixIcon: const Icon(
              CupertinoIcons.search,
              size: 15,
              color: SupportWorkColors.cyan,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 34,
              minHeight: 36,
            ),
            suffixIcon: widget.controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: JourneyStrings.clear,
                    onPressed: () {
                      widget.controller.clear();
                      widget.onQuery('');
                    },
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 14.5,
                      color: SupportWorkColors.cyan,
                    ),
                  ),
            filled: true,
            fillColor: SupportWorkColors.bgPage,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            border: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.borderStrong),
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.borderStrong),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.cyan, width: 1.5),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill('Hôm nay', widget.days == 0, () => widget.onDays(0)),
                _pill(
                  JourneyStrings.last7,
                  widget.days == 7,
                  () => widget.onDays(7),
                ),
                _pill(
                  JourneyStrings.last14,
                  widget.days == 14,
                  () => widget.onDays(14),
                ),
                if (widget.rangeLabel != null)
                  _pill(
                    widget.rangeLabel!,
                    widget.days == null,
                    widget.onDateRange,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: JourneyStrings.dates,
            child: Material(
              color: widget.days == null
                  ? SupportWorkColors.cyanSoft
                  : Colors.transparent,
              borderRadius: SupportWorkRadius.controlBorder,
              child: InkWell(
                borderRadius: SupportWorkRadius.controlBorder,
                hoverColor: SupportWorkColors.panelElevated,
                onTap: widget.onDateRange,
                child: Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(
                      color: widget.days == null
                          ? SupportWorkColors.cyanBorder
                          : SupportWorkColors.border,
                    ),
                  ),
                  child: const Icon(
                    CupertinoIcons.calendar,
                    size: 14.5,
                    color: SupportWorkColors.cyan,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _pill(String label, bool selected, VoidCallback onTap) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? SupportWorkColors.cyanSoft : Colors.transparent,
      borderRadius: SupportWorkRadius.pillBorder,
      child: InkWell(
        borderRadius: SupportWorkRadius.pillBorder,
        hoverColor: SupportWorkColors.panelElevated,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.pillBorder,
            border: Border.all(
              color: selected
                  ? SupportWorkColors.cyanBorder
                  : SupportWorkColors.border,
            ),
          ),
          child: Text(
            label,
            style: SupportWorkText.sans(
              fontSize: 11.5,
              color: selected
                  ? SupportWorkColors.cyan
                  : SupportWorkColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    ),
  );
}
