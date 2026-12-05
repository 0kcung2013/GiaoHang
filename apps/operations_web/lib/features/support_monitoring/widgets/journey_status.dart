import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/utils/support_order_ui.dart';

class JourneyStatus extends StatelessWidget {
  const JourneyStatus({required this.status, super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, border) = switch (status) {
      'delivered' => (
        SupportWorkColors.success,
        SupportWorkColors.successSoft,
        SupportWorkColors.successBorder,
      ),
      'cancelled' || 'returned' => (
        SupportWorkColors.error,
        SupportWorkColors.errorSoft,
        SupportWorkColors.errorBorder,
      ),
      'delivering' || 'picking_up' => (
        SupportWorkColors.cyan,
        SupportWorkColors.cyanSoft,
        SupportWorkColors.cyanBorder,
      ),
      'assigned' || 'confirmed' || 'pending' => (
        SupportWorkColors.warning,
        SupportWorkColors.warningSoft,
        SupportWorkColors.warningBorder,
      ),
      _ => (
        SupportWorkColors.textSecondary,
        SupportWorkColors.neutralSoft,
        SupportWorkColors.neutralBorder,
      ),
    };
    return SupportWorkTag(
      label: SupportOrderUi.statusLabel(status),
      foreground: fg,
      background: bg,
      border: border,
    );
  }
}
