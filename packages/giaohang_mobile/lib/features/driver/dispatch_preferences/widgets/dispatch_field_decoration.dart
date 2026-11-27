import 'package:flutter/material.dart';
import '../../screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

InputDecoration dispatchFieldDecoration(String label, {Widget? suffixIcon}) =>
    InputDecoration(
      labelText: label,
      labelStyle: AppTextStyles.bodyMedium,
      filled: true,
      fillColor: DriverColors.bgCard,
      contentPadding: const EdgeInsets.all(AppSpacing.lg),
      suffixIcon: suffixIcon,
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
        borderSide: BorderSide(color: DriverColors.borderFocus, width: 2),
      ),
    );
