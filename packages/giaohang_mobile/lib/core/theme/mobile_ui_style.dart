import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

/// Thành phần dùng chung đọc style từ app đang mở; mặc định vẫn là Customer.
/// Chỉ chứa giá trị hiển thị, không suy ra role/quyền nghiệp vụ từ theme.
@immutable
class MobileUiStyle extends ThemeExtension<MobileUiStyle> {
  const MobileUiStyle({
    this.isDriver = false,
    this.primary = AppColors.primary,
    this.accent = AppColors.accent,
    this.accentInk = AppColors.accent,
    this.accentLight = AppColors.accentLight,
    this.bgLight = AppColors.bgLight,
    this.bgWarm = AppColors.bgWarm,
    this.textPrimary = AppColors.textPrimary,
    this.textSecondary = AppColors.textSecondary,
    this.textMuted = AppColors.textMuted,
    this.textOnAccent = AppColors.textOnAccent,
    this.border = AppColors.border,
    this.borderFocus = AppColors.borderFocus,
    this.success = AppColors.success,
    this.warning = AppColors.warning,
    this.error = AppColors.error,
    this.radius = const MobileUiRadius(),
  });

  static const standard = MobileUiStyle();
  static MobileUiStyle of(BuildContext context) =>
      Theme.of(context).extension<MobileUiStyle>() ?? standard;

  final bool isDriver;
  final Color primary, accent, accentInk, accentLight, bgLight, bgWarm;
  final Color textPrimary, textSecondary, textMuted, textOnAccent;
  final Color border, borderFocus, success, warning, error;
  final MobileUiRadius radius;
  Color get bgCard => AppColors.bgCard;
  Color get bgDark => AppColors.bgDark;
  Color get bgDarkCard => AppColors.bgDarkCard;
  Color get textOnDark => AppColors.textOnDark;
  Color get info => AppColors.info;
  Color get markerPickup => AppColors.markerPickup;
  Color get markerDrop => AppColors.markerDrop;
  Color get markerDriver => AppColors.markerDriver;
  Color get routeLine => AppColors.routeLine;

  @override
  MobileUiStyle copyWith({bool? isDriver}) => MobileUiStyle(
    isDriver: isDriver ?? this.isDriver,
    primary: primary,
    accent: accent,
    accentInk: accentInk,
    accentLight: accentLight,
    bgLight: bgLight,
    bgWarm: bgWarm,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    textMuted: textMuted,
    textOnAccent: textOnAccent,
    border: border,
    borderFocus: borderFocus,
    success: success,
    warning: warning,
    error: error,
    radius: radius,
  );

  @override
  MobileUiStyle lerp(covariant MobileUiStyle? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return MobileUiStyle(
      isDriver: t < .5 ? isDriver : other.isDriver,
      primary: mix(primary, other.primary),
      accent: mix(accent, other.accent),
      accentInk: mix(accentInk, other.accentInk),
      accentLight: mix(accentLight, other.accentLight),
      bgLight: mix(bgLight, other.bgLight),
      bgWarm: mix(bgWarm, other.bgWarm),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      textOnAccent: mix(textOnAccent, other.textOnAccent),
      border: mix(border, other.border),
      borderFocus: mix(borderFocus, other.borderFocus),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      error: mix(error, other.error),
      radius: t < .5 ? radius : other.radius,
    );
  }
}

@immutable
class MobileUiRadius {
  const MobileUiRadius({
    this.xs = AppRadius.xs,
    this.sm = AppRadius.sm,
    this.md = AppRadius.md,
    this.lg = AppRadius.lg,
    this.xl = AppRadius.xl,
    this.xl2 = AppRadius.xl2,
  });
  final BorderRadius xs, sm, md, lg, xl, xl2;
  BorderRadius get full => AppRadius.full;
}
