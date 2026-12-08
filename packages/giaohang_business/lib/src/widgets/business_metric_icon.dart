import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_sections.dart';
import 'business_room_icon.dart';

enum BusinessGlyph {
  team,
  invite,
  parcel,
  delivered,
  returnParcel,
  truck,
  receipt,
  wallet,
  report,
}

class BusinessMetricIcon extends StatelessWidget {
  const BusinessMetricIcon({super.key, required this.icon, required this.size});

  static const asset = 'assets/business/business_metric_icons.webp';
  static const _crops = <BusinessGlyph, BusinessSpriteCrop>{
    BusinessGlyph.invite: (left: .035, top: .141, span: .300),
    BusinessGlyph.parcel: (left: .354, top: .145, span: .300),
    BusinessGlyph.delivered: (left: .666, top: .162, span: .300),
    BusinessGlyph.returnParcel: (left: .025, top: .544, span: .307),
    BusinessGlyph.truck: (left: .338, top: .537, span: .313),
    BusinessGlyph.receipt: (left: .666, top: .541, span: .306),
  };

  final BusinessGlyph icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final room = switch (icon) {
      BusinessGlyph.team => BusinessSection.people,
      BusinessGlyph.wallet => BusinessSection.finance,
      BusinessGlyph.report => BusinessSection.reports,
      _ => null,
    };
    if (room != null) return BusinessRoomIcon(section: room, size: size);
    return BusinessSprite(
      asset: asset,
      package: 'giaohang_business',
      crop: _crops[icon]!,
      size: size,
    );
  }
}
