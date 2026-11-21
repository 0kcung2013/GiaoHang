import 'package:flutter/material.dart';
import '../../../../../../core/widgets/delivery_stop_marker.dart';

class AddressMapDot extends StatelessWidget {
  const AddressMapDot({
    super.key,
    required this.color,
    required this.label,
    required this.badge,
  });
  static const diameter = DeliveryStopMarker.width;
  static const height = DeliveryStopMarker.height;
  final Color color;
  final String label;
  final String badge;

  @override
  Widget build(BuildContext context) =>
      DeliveryStopMarker(color: color, badge: badge, label: label);
}
