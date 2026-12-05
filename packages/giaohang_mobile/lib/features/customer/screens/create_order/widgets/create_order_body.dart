import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'create_order_form_sections.dart';
import 'demo_autofill_button.dart';
import 'sender_contact_section.dart';

class CreateOrderBody extends StatelessWidget {
  const CreateOrderBody({
    super.key,
    required this.formKey,
    required this.recipientNameController,
    required this.recipientPhoneController,
    required this.noteController,
    required this.itemNameController,
    required this.itemDescriptionController,
    required this.itemWeightController,
    required this.itemCategory,
    required this.cargoImage,
    this.existingCargoImageUrl,
    this.recreateNotice,
    required this.requiredText,
    required this.validatePhone,
    required this.onCategoryChanged,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onRemoveImage,
    required this.onAutofillDemo,
    this.trafficDemoRouteCard,
    this.cargoPricingFields,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController recipientNameController;
  final TextEditingController recipientPhoneController;
  final TextEditingController noteController;
  final TextEditingController itemNameController;
  final TextEditingController itemDescriptionController;
  final TextEditingController itemWeightController;
  final String itemCategory;
  final XFile? cargoImage;
  final String? existingCargoImageUrl;
  final String? recreateNotice;
  final String? Function(String?) Function(String message) requiredText;
  final String? Function(String?) validatePhone;
  final ValueChanged<String> onCategoryChanged;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onRemoveImage;
  final VoidCallback onAutofillDemo;
  final Widget? trafficDemoRouteCard;
  final Widget? cargoPricingFields;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _CreateOrderLayout.fromWidth(constraints.maxWidth);

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  layout.horizontalPadding,
                  AppSpacing.md,
                  layout.horizontalPadding,
                  AppSpacing.xl2,
                ),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  children: [
                    if (recreateNotice != null) ...[
                      _RecreateNoticeCard(message: recreateNotice!),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    DemoAutofillButton(onPressed: onAutofillDemo),
                    const SizedBox(height: AppSpacing.lg),
                    if (trafficDemoRouteCard != null) ...[
                      trafficDemoRouteCard!,
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    CreateOrderRecipientSection(
                      recipientNameController: recipientNameController,
                      recipientPhoneController: recipientPhoneController,
                      noteController: noteController,
                      requiredText: requiredText,
                      validatePhone: validatePhone,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    CreateOrderCargoSection(
                      itemNameController: itemNameController,
                      itemDescriptionController: itemDescriptionController,
                      itemWeightController: itemWeightController,
                      itemCategory: itemCategory,
                      requiredText: requiredText,
                      onCategoryChanged: onCategoryChanged,
                      pricingFields: cargoPricingFields,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    CreateOrderPhotosSection(
                      image: cargoImage,
                      existingImageUrl: existingCargoImageUrl,
                      onPickCamera: onPickCamera,
                      onPickGallery: onPickGallery,
                      onRemove: onRemoveImage,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const SenderContactSection(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CreateOrderLayout {
  const _CreateOrderLayout({
    required this.horizontalPadding,
    required this.maxContentWidth,
  });

  final double horizontalPadding;
  final double maxContentWidth;

  factory _CreateOrderLayout.fromWidth(double width) {
    if (width >= 1024) {
      return const _CreateOrderLayout(
        horizontalPadding: AppSpacing.xl3,
        maxContentWidth: 760,
      );
    }
    if (width >= 600) {
      return const _CreateOrderLayout(
        horizontalPadding: AppSpacing.xl3,
        maxContentWidth: 720,
      );
    }
    return const _CreateOrderLayout(
      horizontalPadding: AppSpacing.screenH,
      maxContentWidth: double.infinity,
    );
  }
}

class _RecreateNoticeCard extends StatelessWidget {
  const _RecreateNoticeCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: SoftMinimalismColors.tint,
        borderRadius: AppRadius.lg,
        border: Border.all(color: SoftMinimalismColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: SoftMinimalismColors.accentInk,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: SoftMinimalismColors.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
