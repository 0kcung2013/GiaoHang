import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import 'support_workspace_theme.dart';

class SupportLookupPanel extends StatelessWidget {
  const SupportLookupPanel({
    required this.width,
    required this.child,
    this.darkHud = false,
    super.key,
  });

  static final barrierColor = SoftMinimalismColors.ink.withValues(alpha: .35);

  final double width;
  final Widget child;
  final bool darkHud;

  @override
  Widget build(BuildContext context) => Theme(
    data: darkHud
        ? reviewHudThemeData(Theme.of(context))
        : supportWorkspaceTheme(context),
    child: Dialog(
      alignment: AlignmentDirectional.centerEnd,
      insetPadding: EdgeInsets.zero,
      backgroundColor: darkHud
          ? ReviewHudColors.bgBase
          : SoftMinimalismColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(
          start: AppRadius.lg.topLeft,
        ),
        side: darkHud
            ? const BorderSide(color: ReviewHudColors.borderStrong)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: width, height: double.infinity, child: child),
    ),
  );
}
