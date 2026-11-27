import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Biến thể Stitch cho Tài khoản, Ví/Thu nhập và Đơn hàng Driver.
abstract final class DriverStitchStyle {
  static const background = SoftMinimalismColors.background;
  static const foreground = SoftMinimalismColors.ink;
  static const secondary = SoftMinimalismColors.muted;
  static const tint = Color(0xFFE5EEFF);
  static const tintLow = SoftMinimalismColors.tint;
  static const plate = Color(0xFFDCE9FF);
  static const accent = SoftMinimalismColors.accent;
  static const accentInk = SoftMinimalismColors.accentInk;
  static const avatar = Color(0xFFFFDBCA);
  static const success = Color(0xFF006C49);
  static const cardRadius = SoftMinimalismRadius.card;

  static TextStyle get heading => AppTextStyles.headingMedium.copyWith(
    color: foreground,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w600,
  );
  static TextStyle get body =>
      AppTextStyles.bodyMedium.copyWith(color: secondary, height: 20 / 14);
  static TextStyle get value => AppTextStyles.labelMedium.copyWith(
    color: foreground,
    height: 18 / 13,
    letterSpacing: 0,
  );
  static TextStyle get caption => AppTextStyles.labelSmall.copyWith(
    color: secondary,
    fontWeight: FontWeight.w600,
    height: 14 / 11,
    letterSpacing: 0,
  );
  static TextStyle get small =>
      AppTextStyles.bodySmall.copyWith(color: secondary, height: 18 / 13);
}
