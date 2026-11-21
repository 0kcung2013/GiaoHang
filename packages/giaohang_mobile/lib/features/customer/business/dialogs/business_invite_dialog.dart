import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_strings.dart';
import '../widgets/business_ui.dart';

Future<String?> showBusinessInviteDialog(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _InviteDialog());

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: AppColors.bgCard,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
    insetPadding: const EdgeInsets.all(AppSpacing.lg),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(BusinessText.invite, style: AppTextStyles.headingMedium),
              const SizedBox(height: AppSpacing.xl2),
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                style: AppTextStyles.bodyMedium,
                decoration: InputDecoration(
                  labelText: BusinessText.email,
                  labelStyle: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.bgLight,
                  border: const OutlineInputBorder(borderRadius: AppRadius.md),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.md,
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: AppRadius.md,
                    borderSide: BorderSide(color: AppColors.borderFocus),
                  ),
                ),
                validator: (value) =>
                    RegExp(
                      r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                    ).hasMatch(value?.trim() ?? '')
                    ? null
                    : BusinessText.invalidEmail,
                onFieldSubmitted: (_) => submit(),
              ),
              const SizedBox(height: AppSpacing.xl2),
              FilledButton(
                style: businessPrimaryButtonStyle(),
                onPressed: submit,
                child: const Text(BusinessText.invite),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text(BusinessText.cancel),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void submit() {
    if (form.currentState!.validate()) {
      Navigator.pop(context, controller.text.trim().toLowerCase());
    }
  }
}
