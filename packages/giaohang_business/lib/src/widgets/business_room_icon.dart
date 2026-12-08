import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_sections.dart';

class BusinessRoomIcon extends StatelessWidget {
  const BusinessRoomIcon({
    super.key,
    required this.section,
    required this.size,
  });
  final BusinessSection section;
  final double size;

  @override
  Widget build(BuildContext context) => BusinessRoomIllustration(
    room: switch (section) {
      BusinessSection.people => BusinessRoomArt.people,
      BusinessSection.orders => BusinessRoomArt.orders,
      BusinessSection.finance => BusinessRoomArt.finance,
      BusinessSection.reports => BusinessRoomArt.reports,
    },
    size: size,
  );
}
