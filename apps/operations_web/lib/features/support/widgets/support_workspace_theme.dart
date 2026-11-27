import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'support_ops_style.dart';

ThemeData supportWorkspaceTheme(BuildContext context) {
  final base = Theme.of(context);
  final scheme = base.colorScheme.copyWith(
    primary: SupportOpsColors.accent,
    onPrimary: Colors.white,
    secondary: SupportOpsColors.ink,
    surface: SupportOpsColors.cardBg,
    onSurface: SupportOpsColors.ink,
    outline: SupportOpsColors.cardBorder,
  );
  return base.copyWith(
    colorScheme: scheme,
    textTheme: base.textTheme.apply(
      fontFamily: AppTextStyles.bodyMedium.fontFamily,
      bodyColor: SupportOpsColors.ink,
      displayColor: SupportOpsColors.ink,
    ),
    scaffoldBackgroundColor: SupportOpsColors.workspaceBg,
    canvasColor: SupportOpsColors.cardBg,
    dividerColor: SupportOpsColors.cardBorder,
    focusColor: SupportOpsColors.accentSoft,
    hoverColor: SupportOpsColors.cardHover,
    splashColor: SupportOpsColors.accent.withValues(alpha: 0.08),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: SupportOpsColors.accent,
      selectionColor: SupportOpsColors.accentSoft,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      labelStyle: AppTextStyles.bodySmall.copyWith(
        color: SupportOpsColors.inkSecondary,
      ),
      hintStyle: AppTextStyles.bodySmall.copyWith(
        color: SupportOpsColors.inkMuted,
      ),
      filled: true,
      fillColor: SupportOpsColors.cardBg,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      border: const OutlineInputBorder(
        borderRadius: AppRadius.sm,
        borderSide: BorderSide(color: SupportOpsColors.cardBorder),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.sm,
        borderSide: BorderSide(color: SupportOpsColors.cardBorder),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.sm,
        borderSide: BorderSide(color: SupportOpsColors.accent, width: 1.5),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: SupportOpsColors.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
      elevation: 16,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: SupportOpsColors.cardBg,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.md,
        side: BorderSide(color: SupportOpsColors.cardBorder),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: SupportOpsColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 44),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sm),
        textStyle: AppTextStyles.labelMedium,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SupportOpsColors.ink,
        backgroundColor: SupportOpsColors.cardBg,
        minimumSize: const Size(48, 44),
        side: const BorderSide(color: SupportOpsColors.cardBorder),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sm),
        textStyle: AppTextStyles.labelMedium,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: SupportOpsColors.inkSecondary,
        minimumSize: const Size(44, 42),
        textStyle: AppTextStyles.labelMedium,
      ),
    ),
  );
}
