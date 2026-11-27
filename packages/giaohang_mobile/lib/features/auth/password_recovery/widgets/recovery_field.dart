import 'package:flutter/material.dart';
import '../../../../core/theme/mobile_ui_style.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../screens/widgets/auth_strings.dart';

class RecoveryField extends StatefulWidget {
  const RecoveryField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.validator,
    required this.enabled,
    this.password = false,
    this.code = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final FormFieldValidator<String> validator;
  final bool enabled;
  final bool password;
  final bool code;
  final ValueChanged<String>? onSubmitted;

  @override
  State<RecoveryField> createState() => _RecoveryFieldState();
}

class _RecoveryFieldState extends State<RecoveryField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    enabled: widget.enabled,
    validator: widget.validator,
    onFieldSubmitted: widget.onSubmitted,
    obscureText: widget.password && _obscure,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: widget.code
        ? TextInputType.number
        : widget.password
        ? TextInputType.visiblePassword
        : TextInputType.emailAddress,
    textInputAction: widget.onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    autofillHints: widget.code
        ? const [AutofillHints.oneTimeCode]
        : widget.password
        ? const [AutofillHints.newPassword]
        : const [AutofillHints.email],
    inputFormatters: widget.code
        ? [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ]
        : null,
    textAlign: widget.code ? TextAlign.center : TextAlign.start,
    style: widget.code
        ? AppTextStyles.displayMedium.copyWith(
            color: MobileUiStyle.of(context).primary,
            letterSpacing: AppSpacing.sm,
          )
        : AppTextStyles.bodyLarge.copyWith(
            color: MobileUiStyle.of(context).textPrimary,
          ),
    cursorColor: MobileUiStyle.of(context).primary,
    decoration: InputDecoration(
      labelText: widget.label,
      hintText: widget.hint,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: AppTextStyles.labelLarge.copyWith(
        color: MobileUiStyle.of(context).textSecondary,
      ),
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: MobileUiStyle.of(context).textSecondary,
        letterSpacing: 0,
      ),
      filled: true,
      fillColor: MobileUiStyle.of(context).bgLight,
      contentPadding: const EdgeInsets.all(AppSpacing.lg),
      errorMaxLines: 3,
      errorStyle: AppTextStyles.bodySmall.copyWith(
        color: MobileUiStyle.of(context).error,
      ),
      border: OutlineInputBorder(
        borderRadius: MobileUiStyle.of(context).radius.lg,
        borderSide: BorderSide(color: MobileUiStyle.of(context).border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: MobileUiStyle.of(context).radius.lg,
        borderSide: BorderSide(color: MobileUiStyle.of(context).border),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: MobileUiStyle.of(context).radius.lg,
        borderSide: BorderSide(color: MobileUiStyle.of(context).border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: MobileUiStyle.of(context).radius.lg,
        borderSide: BorderSide(
          color: MobileUiStyle.of(context).primary,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: MobileUiStyle.of(context).radius.lg,
        borderSide: BorderSide(color: MobileUiStyle.of(context).error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: MobileUiStyle.of(context).radius.lg,
        borderSide: BorderSide(
          color: MobileUiStyle.of(context).error,
          width: 1.5,
        ),
      ),
      suffixIcon: widget.password
          ? IconButton(
              tooltip: _obscure
                  ? AuthStrings.showPassword
                  : AuthStrings.hidePassword,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: widget.enabled
                  ? () => setState(() => _obscure = !_obscure)
                  : null,
              color: MobileUiStyle.of(context).textSecondary,
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 20,
              ),
            )
          : null,
    ),
  );
}
