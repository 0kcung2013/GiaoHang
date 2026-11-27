import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'support_workspace_theme.dart';

class SupportLookupPanel extends StatelessWidget {
  const SupportLookupPanel({
    required this.width,
    required this.child,
    super.key,
  });

  static final barrierColor = SoftMinimalismColors.ink.withValues(alpha: .25);

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: supportWorkspaceTheme(context),
    child: Dialog(
      alignment: AlignmentDirectional.centerEnd,
      insetPadding: EdgeInsets.zero,
      backgroundColor: SoftMinimalismColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(
          start: AppRadius.lg.topLeft,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: width, height: double.infinity, child: child),
    ),
  );
}
