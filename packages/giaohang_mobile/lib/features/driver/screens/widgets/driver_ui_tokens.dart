import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'driver_stitch_style.dart';

/// Vai trò màu của Driver, kế thừa biến thể Stitch đã duyệt.
/// Các marker/tuyến bản đồ giữ token chung để không đổi cách đọc bản đồ.
abstract final class DriverColors {
  static const primary = DriverStitchStyle.foreground;
  static const accent = DriverStitchStyle.accent;
  static const accentInk = DriverStitchStyle.accentInk;
  static const accentLight = DriverStitchStyle.avatar;
  static const success = DriverStitchStyle.success;
  static const warning = Color(0xFF946200);
  static const error = Color(0xFFBA1A1A);
  static const info = AppColors.info;
  static const bgLight = DriverStitchStyle.background;
  static const bgCard = AppColors.bgCard;
  static const bgWarm = DriverStitchStyle.tintLow;
  static const bgDark = AppColors.bgDark;
  static const bgDarkCard = AppColors.bgDarkCard;
  static const textPrimary = DriverStitchStyle.foreground;
  static const textSecondary = DriverStitchStyle.secondary;
  static const textMuted = DriverStitchStyle.secondary;
  static const textOnDark = AppColors.textOnDark;
  static const textOnAccent = DriverStitchStyle.foreground;
  static const border = DriverStitchStyle.tint;
  static const borderFocus = DriverStitchStyle.accentInk;
  static const markerPickup = AppColors.markerPickup;
  static const markerDrop = AppColors.markerDrop;
  static const markerDriver = AppColors.markerDriver;
  static const routeLine = AppColors.routeLine;
}

abstract final class DriverRadius {
  static const xs = AppRadius.sm;
  static const sm = AppRadius.md;
  static const md = AppRadius.lg;
  static const lg = DriverStitchStyle.cardRadius;
  static const xl = DriverStitchStyle.cardRadius;
  static const xl2 = DriverStitchStyle.cardRadius;
  static const full = AppRadius.full;
}
