import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../utils/order_form_validators.dart';
import 'cargo_image_picker.dart';
import 'create_order_inputs.dart';
import 'create_order_options.dart';
import 'order_field_label.dart';
import '../../../../../core/utils/cargo_weight_strings.dart';

class CreateOrderCargoSection extends StatelessWidget {
  const CreateOrderCargoSection({
    super.key,
    required this.itemNameController,
    required this.itemDescriptionController,
    required this.itemWeightController,
    required this.itemCategory,
    required this.requiredText,
    required this.onCategoryChanged,
    this.pricingFields,
  });

  final TextEditingController itemNameController;
  final TextEditingController itemDescriptionController;
  final TextEditingController itemWeightController;
  final String itemCategory;
  final String? Function(String?) Function(String message) requiredText;
  final ValueChanged<String> onCategoryChanged;
  final Widget? pricingFields;

  @override
  Widget build(BuildContext context) {
    return CreateOrderSection(
      icon: Icons.inventory_2_outlined,
      title: 'Thông tin kiện hàng',
      accentColor: AppColors.accent,
      subtitle: 'Mô tả rõ để tài xế xử lý phù hợp',
      children: [
        CreateOrderTextField(
          controller: itemNameController,
          label: 'Tên kiện hàng',
          hint: 'Ví dụ: hồ sơ, bánh kem, quần áo',
          icon: Icons.inventory_2_outlined,
          textInputAction: TextInputAction.next,
          validator: requiredText('Vui lòng nhập tên hàng hoá.'),
          requiredField: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        CreateOrderTextField(
          key: const Key('order-cargo-weight'),
          controller: itemWeightController,
          label: pricingFields == null
              ? CargoWeightStrings.inputLabel
              : CargoWeightStrings.totalInputLabel,
          hint: CargoWeightStrings.inputHint,
          icon: Icons.scale_rounded,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          validator: validateOrderWeight,
          requiredField: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (pricingFields != null) ...[
          pricingFields!,
          const SizedBox(height: AppSpacing.lg),
        ],
        OrderFieldLabel(
          'Danh mục',
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FormField<String>(
          initialValue: itemCategory,
          validator: (_) => validateOrderCategory(itemCategory),
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CargoCategorySelector(
                value: itemCategory,
                onChanged: (value) {
                  field.didChange(value);
                  onCategoryChanged(value);
                },
              ),
              if (field.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    field.errorText!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        CreateOrderTextField(
          controller: itemDescriptionController,
          label: 'Mô tả (tuỳ chọn)',
          hint: 'Kích thước, lưu ý bảo quản hoặc thông tin cần biết',
          icon: Icons.subject_rounded,
          maxLines: 3,
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }
}

class CreateOrderPhotosSection extends StatelessWidget {
  const CreateOrderPhotosSection({
    super.key,
    required this.image,
    this.existingImageUrl,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onRemove,
  });

  final XFile? image;
  final String? existingImageUrl;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        image != null ||
        (existingImageUrl != null && existingImageUrl!.trim().isNotEmpty);
    return CreateOrderSection(
      icon: Icons.photo_camera_outlined,
      title: 'Ảnh kiện hàng',
      requiredField: true,
      accentColor: AppColors.accent,
      children: [
        FormField<String>(
          key: ValueKey('${image?.path}|${existingImageUrl ?? ''}'),
          initialValue: image?.path ?? existingImageUrl,
          validator: (_) =>
              hasPhoto ? null : OrderFormValidationText.photoRequired,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CargoImagePicker(
                image: image,
                existingImageUrl: existingImageUrl,
                onPickCamera: onPickCamera,
                onPickGallery: onPickGallery,
                onRemove: onRemove,
              ),
              if (field.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    field.errorText!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
