import 'package:flutter/material.dart';

enum BusinessTilePalette {
  blue(
    Color(0xfff6f8ff),
    Color(0xffe5ebff),
    Color(0xff4262b1),
    Color(0xff223970),
  ),
  green(
    Color(0xfff3faf7),
    Color(0xffddf3e9),
    Color(0xff12765b),
    Color(0xff175442),
  ),
  amber(
    Color(0xfffff9f0),
    Color(0xffffedd5),
    Color(0xff975627),
    Color(0xff633615),
  ),
  violet(
    Color(0xfff9f6ff),
    Color(0xffeae1ff),
    Color(0xff7150b4),
    Color(0xff4e3384),
  ),
  cyan(
    Color(0xfff2fbff),
    Color(0xffe1f2ff),
    Color(0xff21739d),
    Color(0xff1c496b),
  );

  const BusinessTilePalette(this.surface, this.tint, this.accent, this.ink);

  final Color surface, tint, accent, ink;
}

class BusinessColorTile extends StatelessWidget {
  const BusinessColorTile({
    super.key,
    required this.colors,
    required this.selected,
    required this.open,
    required this.child,
  });

  final BusinessTilePalette colors;
  final bool selected;
  final VoidCallback? open;
  final Widget child;

  static const _radius = BorderRadius.all(Radius.circular(11));

  @override
  Widget build(BuildContext context) => Semantics(
    selected: open == null ? null : selected,
    button: open == null ? null : true,
    child: Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.topRight,
            colors: [colors.surface, colors.tint],
          ),
          borderRadius: _radius,
          border: Border.all(
            color: colors.accent.withValues(alpha: selected ? .78 : .22),
            width: selected ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.ink.withValues(alpha: selected ? .12 : .05),
              blurRadius: selected ? 12 : 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: InkWell(
          onTap: open,
          mouseCursor: open == null ? null : SystemMouseCursors.click,
          borderRadius: _radius,
          hoverColor: colors.accent.withValues(alpha: .07),
          focusColor: colors.accent.withValues(alpha: .16),
          splashColor: colors.accent.withValues(alpha: .11),
          child: child,
        ),
      ),
    ),
  );
}
