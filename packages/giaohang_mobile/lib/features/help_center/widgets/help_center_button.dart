import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:go_router/go_router.dart';

import '../../assistant/utils/assistant_screen_context.dart';
import '../help_center_strings.dart';

class HelpCenterButton extends StatelessWidget {
  const HelpCenterButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: HelpCenterStrings.title,
    onPressed: () {
      final from = captureAssistantScreenContext(context);
      final target = (from != null && from.isNotEmpty)
          ? '/help?from=${Uri.encodeQueryComponent(from)}'
          : '/help';
      context.push(target);
    },
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: MobileUiStyle.of(context).accentInk,
      backgroundColor: MobileUiStyle.of(context).accentLight,
    ),
    icon: const Icon(Icons.support_agent_rounded),
  );
}
