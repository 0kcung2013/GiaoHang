import 'package:flutter/material.dart';

import '../constants/risk_journey_strings.dart';

enum JourneyEndpoint {
  pickup(
    RiskJourneyStrings.pickup,
    'assets/journeys/pickup_pin.webp',
    Icons.inventory_2_rounded,
    Color(0xFF087960),
  ),
  delivery(
    RiskJourneyStrings.delivery,
    'assets/journeys/delivery_pin.webp',
    Icons.home_rounded,
    Color(0xFF2557CB),
  );

  const JourneyEndpoint(this.label, this.asset, this.icon, this.color);

  final String label;
  final String asset;
  final IconData icon;
  final Color color;
}

class JourneyEndpointPin extends StatelessWidget {
  const JourneyEndpointPin(this.endpoint, {required this.size, super.key});

  final JourneyEndpoint endpoint;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    endpoint.asset,
    width: size,
    height: size,
    excludeFromSemantics: true,
    errorBuilder: (context, error, stackTrace) =>
        Icon(endpoint.icon, color: endpoint.color, size: size),
  );
}
