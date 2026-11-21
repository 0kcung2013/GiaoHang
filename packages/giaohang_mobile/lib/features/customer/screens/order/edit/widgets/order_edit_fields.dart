import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../create_order/models/address_picker_result.dart';
import '../../../create_order/utils/vietnam_phone_input.dart';
import '../order_edit_strings.dart';

class OrderEditLocationField extends StatelessWidget {
  const OrderEditLocationField({
    super.key,
    required this.label,
    required this.selection,
    required this.pickup,
    required this.onTap,
  });
  final String label;
  final MapPickerResult selection;
  final bool pickup;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.bgCard,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.md,
      side: BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      enabled: onTap != null,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      leading: Icon(
        pickup ? Icons.my_location_rounded : Icons.location_on_outlined,
        color: pickup ? AppColors.markerPickup : AppColors.markerDrop,
      ),
      title: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      subtitle: Text(selection.address, style: AppTextStyles.bodyMedium),
      trailing: const Icon(
        Icons.edit_outlined,
        size: 20,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

class OrderEditTextField extends StatelessWidget {
  const OrderEditTextField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.maxLength = 200,
    this.multiline = false,
    this.phone = false,
  });
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final int maxLength;
  final bool multiline, phone;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    maxLength: maxLength,
    minLines: 1,
    maxLines: multiline ? 4 : 1,
    keyboardType: phone
        ? TextInputType.phone
        : multiline
        ? TextInputType.multiline
        : TextInputType.text,
    inputFormatters: phone ? const [VietnamPhoneInputFormatter()] : null,
    textInputAction: multiline ? TextInputAction.newline : TextInputAction.next,
    style: AppTextStyles.bodyMedium,
    decoration: InputDecoration(
      labelText: label,
      labelStyle: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textSecondary,
      ),
      floatingLabelStyle: AppTextStyles.labelMedium.copyWith(
        color: AppColors.primary,
      ),
      errorStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
      counterText: '',
      filled: true,
      fillColor: AppColors.bgCard,
      contentPadding: const EdgeInsets.all(AppSpacing.lg),
      border: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.borderFocus),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.error),
      ),
      errorMaxLines: 3,
    ),
  );
}

String? requiredOrderEditField(String? value) =>
    value?.trim().isNotEmpty == true ? null : OrderEditStrings.requiredField;
