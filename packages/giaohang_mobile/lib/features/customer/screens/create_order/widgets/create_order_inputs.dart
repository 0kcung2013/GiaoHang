import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../utils/order_form_validators.dart';
import 'order_field_label.dart';

const createOrderSectionCardKey = Key('create-order-section-card');
const createOrderTextFieldKey = Key('create-order-text-field');

class CreateOrderSection extends StatelessWidget {
  const CreateOrderSection({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.requiredField = false,
    this.accentColor = SoftMinimalismColors.accent,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool requiredField;
  final Color accentColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        key: createOrderSectionCardKey,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: SoftMinimalismRadius.card,
          border: Border.all(
            color: SoftMinimalismColors.outline.withValues(alpha: 0.82),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    borderRadius: AppRadius.md,
                  ),
                  child: Icon(icon, size: 21, color: accentColor),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OrderFieldLabel(
                        title,
                        requiredField: requiredField,
                        style: AppTextStyles.headingSmall.copyWith(
                          color: SoftMinimalismColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: SoftMinimalismColors.muted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            ...children,
          ],
        ),
      ),
    );
  }
}

class CreateOrderTextField extends StatefulWidget {
  const CreateOrderTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.readOnly = false,
    this.onTap,
    this.suffixIcon,
    this.helperText,
    this.autofillHints,
    this.inputFormatters,
    this.maxLength,
    this.requiredField = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? suffixIcon;
  final String? helperText;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final bool requiredField;

  @override
  State<CreateOrderTextField> createState() => _CreateOrderTextFieldState();
}

class _CreateOrderTextFieldState extends State<CreateOrderTextField> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) {
    final isMultiline = widget.maxLines > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrderFieldLabel(
          widget.label,
          requiredField: widget.requiredField,
          style: AppTextStyles.labelMedium.copyWith(
            color: _hasFocus
                ? SoftMinimalismColors.accentInk
                : SoftMinimalismColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Focus(
          onFocusChange: (focused) => setState(() => _hasFocus = focused),
          child: TextFormField(
            key: createOrderTextFieldKey,
            controller: widget.controller,
            readOnly: widget.readOnly,
            onTap: widget.onTap,
            autofillHints: widget.autofillHints,
            cursorColor: SoftMinimalismColors.accent,
            style: AppTextStyles.bodyLarge.copyWith(
              color: SoftMinimalismColors.ink,
              fontWeight: FontWeight.w500,
            ),
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            inputFormatters: widget.inputFormatters,
            validator:
                widget.validator ??
                (widget.requiredField
                    ? requiredOrderText(
                        'Vui lòng nhập ${widget.label.toLowerCase()}.',
                      )
                    : null),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            textAlignVertical: isMultiline
                ? TextAlignVertical.top
                : TextAlignVertical.center,
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixIcon: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: AnimatedContainer(
                  duration: AppDuration.fast,
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _hasFocus
                        ? SoftMinimalismColors.accentTint
                        : AppColors.bgCard,
                    borderRadius: AppRadius.md,
                    border: Border.all(
                      color: _hasFocus
                          ? SoftMinimalismColors.accent.withValues(alpha: 0.2)
                          : SoftMinimalismColors.outline,
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: _hasFocus
                        ? SoftMinimalismColors.accent
                        : SoftMinimalismColors.muted,
                    size: 19,
                  ),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 58,
                minHeight: 56,
              ),
              suffixIcon: widget.suffixIcon,
              helperText: widget.helperText,
              counterText: widget.maxLength == null ? null : '',
              hintStyle: AppTextStyles.bodyMedium.copyWith(
                color: SoftMinimalismColors.muted,
              ),
              helperStyle: AppTextStyles.bodySmall.copyWith(
                color: SoftMinimalismColors.muted,
              ),
              filled: true,
              fillColor: SoftMinimalismColors.background,
              border: _inputBorder(SoftMinimalismColors.outline),
              enabledBorder: _inputBorder(SoftMinimalismColors.outline),
              focusedBorder: _inputBorder(
                SoftMinimalismColors.accent,
                width: 1.5,
              ),
              errorBorder: _inputBorder(AppColors.error),
              focusedErrorBorder: _inputBorder(AppColors.error, width: 1.5),
              contentPadding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                isMultiline ? AppSpacing.md : AppSpacing.lg,
                AppSpacing.lg,
                isMultiline ? AppSpacing.md : AppSpacing.lg,
              ),
              errorStyle: AppTextStyles.bodySmall.copyWith(
                color: AppColors.error,
              ),
              errorMaxLines: 2,
            ),
          ),
        ),
      ],
    );
  }
}

OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
  return OutlineInputBorder(
    borderRadius: AppRadius.lg,
    borderSide: BorderSide(color: color, width: width),
  );
}
