import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../pickup_handoff_strings.dart';

class PickupCodeField extends StatelessWidget {
  const PickupCodeField({
    super.key,
    required this.onChanged,
    this.enabled = true,
  });
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('pickup-code-input'),
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 4,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: onChanged,
          style: AppTextStyles.headingLarge.copyWith(letterSpacing: 12),
          decoration: InputDecoration(
            labelText: PickupHandoffStrings.codeLabel,
            labelStyle: AppTextStyles.bodyMedium,
            helperText: PickupHandoffStrings.driverCodeHint,
            helperMaxLines: 2,
            helperStyle: AppTextStyles.bodySmall.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
            ),
            filled: true,
            fillColor: MobileUiStyle.of(context).bgLight,
            counterText: '',
            enabledBorder: OutlineInputBorder(
              borderRadius: MobileUiStyle.of(context).radius.md,
              borderSide: BorderSide(color: MobileUiStyle.of(context).border),
            ),
            border: OutlineInputBorder(
              borderRadius: MobileUiStyle.of(context).radius.md,
              borderSide: BorderSide(color: MobileUiStyle.of(context).border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: MobileUiStyle.of(context).radius.md,
              borderSide: BorderSide(
                color: MobileUiStyle.of(context).borderFocus,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
