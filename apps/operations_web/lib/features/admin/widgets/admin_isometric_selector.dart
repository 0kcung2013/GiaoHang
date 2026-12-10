import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';

abstract final class AdminIsometricColors {
  static const cyan = Color(0xFF9CDAFF);
  static const amber = Color(0xFFFFCD89);
  static const emerald = Color(0xFF82F5D1);
  static const coral = Color(0xFFFFA5B1);
  static const violet = Color(0xFFCEC2FF);
}

class AdminIsometricOption {
  const AdminIsometricOption({
    required this.label,
    required this.asset,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.selected,
    this.badge,
    this.badgeLabel,
    this.assetFolder,
    this.key,
    this.trailingIcon = Icons.chevron_right_rounded,
  });

  final String label;
  final String asset;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
  final bool? selected;
  final String? badge;
  final String? badgeLabel;
  final String? assetFolder;
  final Key? key;
  final IconData trailingIcon;
}

class AdminIsometricSelector extends StatelessWidget {
  const AdminIsometricSelector({
    super.key,
    required this.assetFolder,
    required this.options,
    this.workspaceHeight,
  });

  final String assetFolder;
  final List<AdminIsometricOption> options;
  final double? workspaceHeight;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = options.length;
          final width = constraints.maxWidth;
          final wide = width >= 656;
          final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
          final height = workspaceHeight ?? MediaQuery.sizeOf(context).height;
          final compact = height < (wide ? 465 : 550);
          final mini =
              !largeText &&
              width >= 280 &&
              ((count == 4 && compact && !wide) || (count == 3 && width < 375));
          final artSize = switch ((wide, compact, largeText, mini)) {
            (_, _, true, _) || (_, _, _, true) => 68.0,
            (true, true, _, _) => 82.0,
            (true, false, _, _) => 154.0,
            _ => 100.0,
          };
          final labelHeight = MediaQuery.textScalerOf(context).scale(
            mini
                ? 32
                : !wide && count > 2
                ? 40
                : 26,
          );

          Widget tile(AdminIsometricOption option) => _IsometricTile(
            option: option,
            assetFolder: assetFolder,
            mini: mini,
            artSize: artSize,
            labelHeight: labelHeight,
          );

          Widget row(
            Iterable<AdminIsometricOption> items, {
            bool horizontalScroll = false,
          }) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, option) in items.indexed) ...[
                if (index > 0)
                  SizedBox(width: mini ? AppSpacing.xs : AppSpacing.md),
                if (horizontalScroll)
                  SizedBox(width: largeText ? 185 : 140, child: tile(option))
                else
                  Expanded(child: tile(option)),
              ],
            ],
          );

          if (largeText || width < 280) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: row(options, horizontalScroll: true),
            );
          }
          if (count != 4 || wide || mini) return row(options);
          return Column(
            children: [
              row(options.take(2)),
              const SizedBox(height: AppSpacing.md),
              row(options.skip(2)),
            ],
          );
        },
      ),
    );
  }
}

class _IsometricTile extends StatefulWidget {
  const _IsometricTile({
    required this.option,
    required this.assetFolder,
    required this.mini,
    required this.artSize,
    required this.labelHeight,
  });

  final AdminIsometricOption option;
  final String assetFolder;
  final bool mini;
  final double artSize;
  final double labelHeight;

  @override
  State<_IsometricTile> createState() => _IsometricTileState();
}

class _IsometricTileState extends State<_IsometricTile> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final option = widget.option;
    final accent = option.accent;
    final selected = option.selected == true;
    final enabled = option.onTap != null;
    final highlighted = selected || _hovered || _focused;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final radius = BorderRadius.circular(14);
    final label = Text(
      option.label,
      textAlign: widget.mini ? TextAlign.center : TextAlign.start,
      style: (widget.mini ? AppTextStyles.labelSmall : AppTextStyles.labelLarge)
          .copyWith(
            color: !enabled
                ? ReviewHudColors.textMuted
                : selected
                ? accent
                : ReviewHudColors.text,
            fontWeight: FontWeight.w700,
          ),
    );

    return Semantics(
      button: true,
      selected: option.selected,
      enabled: enabled,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: RadialGradient(
            center: const Alignment(0, -0.38),
            radius: 0.84,
            colors: [
              highlighted ? const Color(0xFF1C4273) : const Color(0xFF152E51),
              const Color(0xFF0A172C),
            ],
          ),
          boxShadow: [
            if (selected)
              BoxShadow(color: accent.withValues(alpha: 0.10), blurRadius: 14),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: option.key,
            onTap: option.onTap,
            onHover: (value) => setState(() => _hovered = value),
            onFocusChange: (value) => setState(() => _focused = value),
            mouseCursor: enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            overlayColor: WidgetStatePropertyAll(
              accent.withValues(alpha: 0.09),
            ),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: _focused
                      ? ReviewHudColors.cyan
                      : selected
                      ? accent.withValues(alpha: 0.82)
                      : Color(_hovered ? 0xFF6183AD : 0xFF2B4668),
                  width: _focused ? 2 : 1,
                ),
              ),
              child: Stack(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SizedBox(
                          height: widget.artSize,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const CustomPaint(painter: _CircuitTraces()),
                              Center(
                                child: AnimatedSlide(
                                  offset: highlighted
                                      ? const Offset(0, -0.035)
                                      : Offset.zero,
                                  duration: duration,
                                  curve: Curves.easeOutCubic,
                                  child: AnimatedScale(
                                    scale: highlighted ? 1.055 : 1,
                                    duration: duration,
                                    curve: Curves.easeOutCubic,
                                    child: Image.asset(
                                      'assets/admin/${option.assetFolder ?? widget.assetFolder}/${option.asset}.webp',
                                      height: widget.artSize,
                                      width: widget.artSize,
                                      excludeFromSemantics: true,
                                      errorBuilder: (_, _, _) => Icon(
                                        option.icon,
                                        color: accent,
                                        size: widget.artSize * 0.46,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: widget.mini
                            ? const EdgeInsets.fromLTRB(4, 3, 4, 7)
                            : const EdgeInsets.fromLTRB(12, 4, 10, 10),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: widget.labelHeight,
                          ),
                          child: widget.mini
                              ? Center(child: label)
                              : Row(
                                  children: [
                                    Expanded(child: label),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: selected
                                            ? accent.withValues(alpha: 0.14)
                                            : const Color(0xFF1A2D49),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(5),
                                        child: Icon(
                                          selected
                                              ? Icons
                                                    .keyboard_arrow_down_rounded
                                              : option.trailingIcon,
                                          color: selected
                                              ? accent
                                              : ReviewHudColors.textSecondary,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (option.badge case final badge?)
                    Positioned(
                      top: 9,
                      right: 9,
                      child: Semantics(
                        label: option.badgeLabel,
                        excludeSemantics: option.badgeLabel != null,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFF242242),
                            borderRadius: AppRadius.full,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            child: Text(
                              badge,
                              style: AppTextStyles.mono.copyWith(
                                color: accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircuitTraces extends CustomPainter {
  const _CircuitTraces();

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final y = size.height * 0.79;
    final trace = Paint()
      ..color = const Color(0x55599DFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final terminal = Paint()..color = const Color(0x797CB9FF);

    for (final direction in [-1.0, 1.0]) {
      final lead = (mid * 0.5).clamp(0.0, 32.0);
      final end = mid + direction * (mid - 16);
      final point = Offset(end, y - 10);
      canvas.drawPath(
        Path()
          ..moveTo(mid, y + 21)
          ..lineTo(mid + direction * lead, y + 21)
          ..lineTo(end, y - 1)
          ..lineTo(point.dx, point.dy),
        trace,
      );
      canvas.drawCircle(point, 2, terminal);
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitTraces oldDelegate) => false;
}
