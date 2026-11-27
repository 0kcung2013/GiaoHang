import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:go_router/go_router.dart';

import '../help_center_strings.dart';

class HelpCenterButton extends StatelessWidget {
  const HelpCenterButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: HelpCenterStrings.title,
    onPressed: () => context.push('/help'),
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: MobileUiStyle.of(context).accentInk,
      backgroundColor: MobileUiStyle.of(context).accentLight,
    ),
    icon: const Icon(Icons.support_agent_rounded),
  );
}
