import 'package:flutter/material.dart';
import '../../widgets/driver_stitch_style.dart';

/// Giữ API của phần Tài khoản, dùng chung biến thể Stitch của Driver.
abstract final class DriverAccountStyle {
  static const background = DriverStitchStyle.background;
  static const foreground = DriverStitchStyle.foreground;
  static const secondary = DriverStitchStyle.secondary;
  static const tint = DriverStitchStyle.tint;
  static const tintLow = DriverStitchStyle.tintLow;
  static const plate = DriverStitchStyle.plate;
  static const accent = DriverStitchStyle.accent;
  static const accentInk = DriverStitchStyle.accentInk;
  static const avatar = DriverStitchStyle.avatar;
  static const success = DriverStitchStyle.success;
  static const cardRadius = DriverStitchStyle.cardRadius;
  static TextStyle get heading => DriverStitchStyle.heading;
  static TextStyle get body => DriverStitchStyle.body;
  static TextStyle get value => DriverStitchStyle.value;
  static TextStyle get caption => DriverStitchStyle.caption;
  static TextStyle get small => DriverStitchStyle.small;
}
