import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import 'support_work_theme.dart';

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
        : supportWorkThemeData(Theme.of(context)),
    child: Dialog(
      alignment: AlignmentDirectional.centerEnd,
      insetPadding: EdgeInsets.zero,
      backgroundColor: darkHud
          ? ReviewHudColors.bgBase
          : SupportWorkColors.bgPage,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(
          start: AppRadius.lg.topLeft,
        ),
        side: BorderSide(
          color: darkHud
              ? ReviewHudColors.borderStrong
              : SupportWorkColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: width, height: double.infinity, child: child),
    ),
  );
}
