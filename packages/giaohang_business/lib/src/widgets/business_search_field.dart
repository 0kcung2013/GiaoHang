import 'package:flutter/material.dart';

import 'business_charts.dart';
import 'business_form_controls.dart';

class BusinessSearchField extends StatelessWidget {
  const BusinessSearchField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.hint,
    this.caption,
    this.onSubmitted,
    this.maxLength = 100,
    this.showSubmitButton = true,
    this.submitTooltip = 'Tìm đơn',
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? caption;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final int maxLength;
  final bool showSubmitButton;
  final String submitTooltip;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final input = ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        style: Theme.of(context).textTheme.bodyMedium,
        keyboardType: keyboardType,
        textInputAction: TextInputAction.search,
        maxLength: maxLength,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint ?? label,
          constraints: const BoxConstraints(minHeight: 48),
          counterText: '',
          prefixIconConstraints: const BoxConstraints(
            minWidth: 42,
            minHeight: 48,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: BusinessVisual.accent,
            size: 19,
          ),
          suffixIcon:
              value.text.isEmpty && !(showSubmitButton && onSubmitted != null)
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (value.text.isNotEmpty)
                      IconButton(
                        tooltip: 'Xóa tìm kiếm',
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    if (onSubmitted case final submit? when showSubmitButton)
                      IconButton(
                        tooltip: submitTooltip,
                        onPressed: () => submit(controller.text),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                      ),
                  ],
                ),
        ),
      ),
    );
    return caption == null ? input : BusinessFieldLabel(caption!, child: input);
  }
}
