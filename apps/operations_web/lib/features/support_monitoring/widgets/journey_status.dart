import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/journey_palette.dart';
import '../../support_orders/utils/support_order_ui.dart';

class JourneyStatus extends StatelessWidget {
  const JourneyStatus({required this.status, super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'delivered' => (JourneyPalette.infoBg, JourneyPalette.infoText),
      'cancelled' ||
      'returned' => (JourneyPalette.criticalBg, JourneyPalette.criticalText),
      'delivering' ||
      'picking_up' => (JourneyPalette.accentSoft, JourneyPalette.accentDark),
      _ => (JourneyPalette.subtleBg, JourneyPalette.inkSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.xs),
      child: Text(
        SupportOrderUi.statusLabel(status),
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 10.5,
          color: fg,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
    );
  }
}
