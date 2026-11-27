import 'package:flutter/material.dart';

abstract final class JourneyPalette {
  static const workspaceBg = Color(0xFF0B151C);
  static const cardBg = Color(0xFF11232D);
  static const cardBorder = Color(0xFF314854);
  static const cardHover = Color(0xFF223B47);
  static const subtleBg = Color(0xFF1A303C);
  static const ink = Color(0xFFECF5F5);
  static const inkSecondary = Color(0xFFCADBE0);
  static const inkMuted = Color(0xFFA5BBC4);
  static const accent = Color(0xFF72DFBF);
  static const accentSoft = Color(0xFF184039);
  static const accentBorder = Color(0xFF488877);
  static const accentDark = Color(0xFF9EEBD4);
  static const criticalBg = Color(0xFF492E32);
  static const criticalText = Color(0xFFFFBCAC);
  static const criticalBorder = Color(0xFF865057);
  static const infoBg = Color(0xFF203C53);
  static const infoText = Color(0xFFA6D3FF);
  static const track = Color(0xFF8296A2);
  // Invert tile luminance into the dashboard palette; overlays retain their colors.
  static const mapFilter = ColorFilter.matrix([
    -.18,
    -.23,
    -.09,
    0,
    145,
    -.18,
    -.25,
    -.09,
    0,
    160,
    -.17,
    -.25,
    -.09,
    0,
    167,
    0,
    0,
    0,
    1,
    0,
  ]);
}
