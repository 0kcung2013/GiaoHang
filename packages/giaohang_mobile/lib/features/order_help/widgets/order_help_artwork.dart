import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../models/order_help_option.dart';

/// The label and description are announced by the parent action.
enum OrderHelpArtwork {
  missing(Icons.search_rounded),
  delay(Icons.schedule_rounded),
  contact(Icons.phone_disabled_rounded),
  cargo(Icons.inventory_2_outlined),
  payment(Icons.payments_outlined),
  other(Icons.forum_rounded),
  support(Icons.support_agent_rounded),
  safety(Icons.health_and_safety_outlined),
  report(Icons.flag_outlined);

  const OrderHelpArtwork(this.fallback);
  final IconData fallback;

  static OrderHelpArtwork forOption(OrderHelpOption option) {
    if (option == customerMissingDeliveryOption) return missing;
    return switch (option.category) {
      RiskCategory.deliveryDelay => delay,
      RiskCategory.contactIssue => contact,
      RiskCategory.cargoIssue => cargo,
      RiskCategory.payment => payment,
      RiskCategory.safety => safety,
      _ => option.channel == OrderHelpChannel.risk ? report : other,
    };
  }

  Widget image(double size) => Image.asset(
    'assets/images/order_help/$name.webp',
    package: 'giaohang_mobile',
    width: size,
    height: size,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
    errorBuilder: (_, error, stack) => SizedBox.square(
      dimension: size,
      child: Icon(fallback, size: size * .75),
    ),
  );
}
