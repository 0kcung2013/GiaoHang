import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../core/theme/mobile_ui_style.dart';
import 'driver_ui_tokens.dart';

/// Áp dụng tại MaterialApp của Driver để cả route/sheet dùng chung đều nhận style.
abstract final class DriverStitchTheme {
  static const identity = MobileUiStyle(
    isDriver: true,
    primary: DriverColors.primary,
    accent: DriverColors.accent,
    accentInk: DriverColors.accentInk,
    accentLight: DriverColors.accentLight,
    bgLight: DriverColors.bgLight,
    bgWarm: DriverColors.bgWarm,
    textPrimary: DriverColors.textPrimary,
    textSecondary: DriverColors.textSecondary,
    textMuted: DriverColors.textMuted,
    textOnAccent: DriverColors.textOnAccent,
    border: DriverColors.border,
    borderFocus: DriverColors.borderFocus,
    success: DriverColors.success,
    warning: DriverColors.warning,
    error: DriverColors.error,
    radius: MobileUiRadius(
      xs: DriverRadius.xs,
      sm: DriverRadius.sm,
      md: DriverRadius.md,
      lg: DriverRadius.lg,
      xl: DriverRadius.xl,
      xl2: DriverRadius.xl2,
    ),
  );

  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(seedColor: DriverColors.accent)
        .copyWith(
          primary: DriverColors.accentInk,
          onPrimary: Colors.white,
          primaryContainer: DriverColors.accentLight,
          onPrimaryContainer: DriverColors.primary,
          secondary: DriverColors.textSecondary,
          surface: DriverColors.bgCard,
          onSurface: DriverColors.textPrimary,
          onSurfaceVariant: DriverColors.textSecondary,
          outline: DriverColors.border,
          error: DriverColors.error,
        );
    final primary = FilledButton.styleFrom(
      backgroundColor: DriverColors.accent,
      foregroundColor: DriverColors.textOnAccent,
      minimumSize: const Size(48, 52),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      shape: const StadiumBorder(),
      textStyle: AppTextStyles.labelLarge,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.bodyMedium.fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: DriverColors.bgLight,
      textTheme: TextTheme(
        bodyMedium: AppTextStyles.bodyMedium.copyWith(
          color: DriverColors.textPrimary,
        ),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(
          color: DriverColors.textPrimary,
        ),
        titleMedium: AppTextStyles.headingSmall.copyWith(
          color: DriverColors.textPrimary,
        ),
      ),
      extensions: const [identity],
      appBarTheme: AppBarTheme(
        backgroundColor: DriverColors.bgLight,
        foregroundColor: DriverColors.primary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppTextStyles.headingMedium.copyWith(
          color: DriverColors.primary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: primary),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: primary.copyWith(elevation: const WidgetStatePropertyAll(0)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: DriverColors.accentInk,
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: AppTextStyles.labelLarge,
          side: const BorderSide(color: DriverColors.border),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: DriverColors.accentInk,
          minimumSize: const Size(48, 48),
          textStyle: AppTextStyles.labelMedium,
          shape: const StadiumBorder(),
        ),
      ),
      cardTheme: const CardThemeData(
        color: DriverColors.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: DriverRadius.lg),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: DriverColors.bgCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: DriverColors.bgCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: DriverRadius.lg),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DriverColors.bgWarm,
        contentPadding: const EdgeInsets.all(16),
        border: const OutlineInputBorder(
          borderRadius: DriverRadius.md,
          borderSide: BorderSide(color: DriverColors.border),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: DriverRadius.md,
          borderSide: BorderSide(color: DriverColors.border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: DriverRadius.md,
          borderSide: BorderSide(color: DriverColors.borderFocus, width: 1.5),
        ),
      ),
    );
  }
}
