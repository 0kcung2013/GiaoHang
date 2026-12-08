import 'package:flutter/material.dart';

import 'business_charts.dart';

const _radius = BorderRadius.all(Radius.circular(12));
const _fieldColor = Color(0xfffcfbff);

InputDecorationTheme businessInputTheme() => const InputDecorationTheme(
  filled: true,
  fillColor: _fieldColor,
  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  labelStyle: TextStyle(color: BusinessVisual.muted),
  hintStyle: TextStyle(color: BusinessVisual.muted),
  border: OutlineInputBorder(borderRadius: _radius),
  enabledBorder: OutlineInputBorder(
    borderRadius: _radius,
    borderSide: BorderSide(color: BusinessVisual.line),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: _radius,
    borderSide: BorderSide(color: BusinessVisual.accent, width: 1.5),
  ),
);

ButtonStyle businessControlStyle({
  bool selected = false,
  bool compact = false,
}) => OutlinedButton.styleFrom(
  foregroundColor: selected ? BusinessVisual.accent : BusinessVisual.ink,
  backgroundColor: selected ? BusinessVisual.tint : _fieldColor,
  side: BorderSide(
    color: selected ? BusinessVisual.accent : BusinessVisual.line,
  ),
  shape: const RoundedRectangleBorder(borderRadius: _radius),
  visualDensity: VisualDensity.standard,
  minimumSize: Size(0, compact ? 40 : 48),
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
  textStyle: TextStyle(
    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
  ),
);

class BusinessFieldLabel extends StatelessWidget {
  const BusinessFieldLabel(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: BusinessVisual.muted,
          ),
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

class BusinessSelect<T> extends StatefulWidget {
  const BusinessSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.showLabel = true,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  final IconData? icon;
  final bool showLabel;

  @override
  State<BusinessSelect<T>> createState() => _BusinessSelectState<T>();
}

class _BusinessSelectState<T> extends State<BusinessSelect<T>> {
  final _focus = FocusNode();
  final _firstOption = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    _firstOption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BusinessSelect(
      :label,
      :value,
      :options,
      :onChanged,
      :icon,
      :showLabel,
    ) = widget;
    final selection = options[value] ?? label;
    final menu = LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        childFocusNode: _focus,
        crossAxisUnconstrained: false,
        onOpen: () => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _firstOption.context != null)
            _firstOption.requestFocus();
        }),
        alignmentOffset: const Offset(0, 6),
        style: MenuStyle(
          alignment: AlignmentDirectional.bottomStart,
          visualDensity: VisualDensity.standard,
          padding: const WidgetStatePropertyAll(EdgeInsets.all(5)),
          backgroundColor: const WidgetStatePropertyAll(Colors.white),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(7),
          minimumSize: WidgetStatePropertyAll(Size(box.maxWidth, 0)),
          maximumSize: WidgetStatePropertyAll(Size(box.maxWidth, 320)),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: _radius,
              side: BorderSide(color: BusinessVisual.line),
            ),
          ),
        ),
        menuChildren: [
          for (final option in options.entries)
            MenuItemButton(
              focusNode: option.key == options.keys.first ? _firstOption : null,
              onPressed: () => onChanged?.call(option.key),
              trailingIcon: option.key == value
                  ? const Icon(Icons.check_rounded, size: 17)
                  : null,
              style: MenuItemButton.styleFrom(
                minimumSize: const Size(0, 44),
                visualDensity: VisualDensity.standard,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                foregroundColor: option.key == value
                    ? BusinessVisual.accent
                    : BusinessVisual.ink,
                backgroundColor: option.key == value
                    ? BusinessVisual.tint
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: TextStyle(
                  fontWeight: option.key == value
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              child: Text(
                option.value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        builder: (context, controller, _) => Semantics(
          label: label,
          expanded: controller.isOpen,
          child: OutlinedButton(
            focusNode: _focus,
            style: businessControlStyle(
              selected: controller.isOpen,
              compact: !showLabel,
            ),
            onPressed: onChanged == null
                ? null
                : () {
                    if (controller.isOpen) {
                      controller.close();
                    } else {
                      controller.open();
                    }
                  },
            child: Row(
              children: [
                if (icon case final leading?) ...[
                  Icon(leading, size: 17, color: BusinessVisual.accent),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    selection,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  controller.isOpen
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 19,
                  color: BusinessVisual.accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return showLabel ? BusinessFieldLabel(label, child: menu) : menu;
  }
}

class BusinessChoice extends StatelessWidget {
  const BusinessChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.icon,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final IconData? icon;
  final int? count;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: OutlinedButton(
      onPressed: onPressed,
      style: businessControlStyle(selected: selected, compact: true),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final leading?) ...[
            Icon(leading, size: 17),
            const SizedBox(width: 7),
          ],
          Flexible(child: Text(label)),
          if (count case final value?) ...[
            const SizedBox(width: 7),
            DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? Colors.white : BusinessVisual.tint,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  '$value',
                  style: const TextStyle(color: BusinessVisual.accent),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class BusinessFilterGrid extends StatelessWidget {
  const BusinessFilterGrid({
    super.key,
    required this.children,
    required this.weights,
  }) : assert(children.length == weights.length);

  final List<Widget> children;
  final List<int> weights;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 12.0;
      final textScaler = MediaQuery.textScalerOf(context);
      final columns = box.maxWidth >= textScaler.scale(900)
          ? children.length
          : box.maxWidth >= textScaler.scale(520)
          ? 2
          : 1;
      if (columns == children.length) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const SizedBox(width: gap),
              Expanded(flex: weights[index], child: child),
            ],
          ],
        );
      }
      final space = box.maxWidth - gap * (columns - 1);
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children)
            SizedBox(width: space / columns, child: child),
        ],
      );
    },
  );
}
