import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_strings.dart';

Future<bool?> showBusinessRevokeDialog(BuildContext context) =>
    showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.bgCard,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl),
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(BusinessText.revoke, style: AppTextStyles.headingMedium),
                const SizedBox(height: AppSpacing.md),
                Text(BusinessText.revokeHint, style: AppTextStyles.bodyMedium),
                const SizedBox(height: AppSpacing.xl2),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.textOnAccent,
                    minimumSize: const Size(48, 52),
                    textStyle: AppTextStyles.labelLarge,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.md,
                    ),
                  ),
                  child: const Text(BusinessText.revoke),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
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
