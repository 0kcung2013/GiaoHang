import 'package:flutter/material.dart';
import '../../../../core/theme/mobile_ui_style.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'auth_strings.dart';

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.onSubmitted,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      autofillHints: autofillHints,
      textCapitalization: textCapitalization,
      style: AppTextStyles.bodyMedium.copyWith(
        color: MobileUiStyle.of(context).textPrimary,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          color: MobileUiStyle.of(context).textSecondary,
        ),
        prefixIcon: Icon(
          icon,
          color: MobileUiStyle.of(context).primary,
          size: 20,
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: MobileUiStyle.of(context).bgLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
          borderSide: BorderSide(color: MobileUiStyle.of(context).border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
          borderSide: BorderSide(color: MobileUiStyle.of(context).border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
          borderSide: BorderSide(
            color: MobileUiStyle.of(context).primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
          borderSide: BorderSide(color: MobileUiStyle.of(context).error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
          borderSide: BorderSide(
            color: MobileUiStyle.of(context).error,
            width: 1.5,
          ),
        ),
        errorStyle: AppTextStyles.bodySmall.copyWith(
          color: MobileUiStyle.of(context).error,
        ),
      ),
    );
  }
}

class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: MobileUiStyle.of(context).error.withValues(alpha: 0.08),
          borderRadius: MobileUiStyle.of(context).radius.md,
          border: Border.all(
            color: MobileUiStyle.of(context).error.withValues(alpha: 0.24),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: MobileUiStyle.of(context).error,
              size: 19,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.bodySmall.copyWith(
                  color: MobileUiStyle.of(context).textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.busyLabel,
    required this.isBusy,
    required this.onPressed,
  });

  final String label;
  final String busyLabel;
  final bool isBusy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: isBusy ? null : onPressed,
        icon: Icon(
          isBusy ? Icons.hourglass_top_rounded : Icons.arrow_forward_rounded,
          size: 19,
        ),
        label: Text(isBusy ? busyLabel : label),
        style: FilledButton.styleFrom(
          backgroundColor: MobileUiStyle.of(context).accent,
          disabledBackgroundColor: MobileUiStyle.of(
            context,
          ).accent.withValues(alpha: 0.5),
          foregroundColor: MobileUiStyle.of(context).textOnAccent,
          textStyle: AppTextStyles.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: MobileUiStyle.of(context).radius.full,
          ),
          elevation: 0,
        ),
      ),
    );
  }
}

class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({
    super.key,
    required this.isBusy,
    required this.onPressed,
  });

  final bool isBusy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: isBusy ? null : onPressed,
        icon: Icon(
          Icons.g_mobiledata_rounded,
          color: MobileUiStyle.of(context).info,
          size: 28,
        ),
        label: const Text(AuthStrings.loginWithGoogle),
        style: OutlinedButton.styleFrom(
          foregroundColor: MobileUiStyle.of(context).textPrimary,
          backgroundColor: MobileUiStyle.of(context).bgCard,
          side: BorderSide(color: MobileUiStyle.of(context).border),
          textStyle: AppTextStyles.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: MobileUiStyle.of(context).radius.full,
          ),
        ),
      ),
    );
  }
}

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: MobileUiStyle.of(context).border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            AuthStrings.or,
            style: AppTextStyles.bodySmall.copyWith(
              color: MobileUiStyle.of(context).textMuted,
            ),
          ),
        ),
        Expanded(child: Divider(color: MobileUiStyle.of(context).border)),
      ],
    );
  }
}

class AuthSwitchPrompt extends StatelessWidget {
  const AuthSwitchPrompt({
    super.key,
    required this.prompt,
    required this.actionLabel,
    required this.onPressed,
  });

  final String prompt;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '$prompt ',
          style: AppTextStyles.bodySmall.copyWith(
            color: MobileUiStyle.of(context).textSecondary,
          ),
        ),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: MobileUiStyle.of(context).accentInk,
            minimumSize: const Size(48, 48),
            textStyle: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}
