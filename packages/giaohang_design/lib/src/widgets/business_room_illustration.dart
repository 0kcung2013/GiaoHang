import 'package:flutter/material.dart';

enum BusinessRoomArt { people, orders, finance, reports }

class BusinessRoomIllustration extends StatelessWidget {
  const BusinessRoomIllustration({
    super.key,
    required this.room,
    required this.size,
  });

  static const asset = 'assets/business/room_icons.webp';
  static const _crops = {
    BusinessRoomArt.people: (left: .083, top: .078, span: .394),
    BusinessRoomArt.orders: (left: .536, top: .087, span: .389),
    BusinessRoomArt.finance: (left: .079, top: .548, span: .394),
    BusinessRoomArt.reports: (left: .537, top: .541, span: .395),
  };

  final BusinessRoomArt room;
  final double size;

  @override
  Widget build(BuildContext context) => BusinessSprite(
    asset: asset,
    package: 'giaohang_design',
    crop: _crops[room]!,
    size: size,
  );
}

typedef BusinessSpriteCrop = ({double left, double top, double span});

/// Frames a single illustration in a transparent square sprite sheet.
class BusinessSprite extends StatelessWidget {
  const BusinessSprite({
    super.key,
    required this.asset,
    required this.crop,
    required this.size,
    this.package,
  });

  final String asset;
  final String? package;
  final BusinessSpriteCrop crop;
  final double size;

  @override
  Widget build(BuildContext context) {
    final atlasSize = size / crop.span;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: -crop.left * atlasSize,
            top: -crop.top * atlasSize,
            width: atlasSize,
            height: atlasSize,
            child: Image.asset(
              asset,
              package: package,
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}
