import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';

Future<bool> showAddressConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xl2),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color:
                    (destructive
                            ? AppColors.error
                            : SoftMinimalismColors.accent)
                        .withValues(alpha: 0.1),
                borderRadius: AppRadius.lg,
              ),
              child: Icon(
                destructive
                    ? Icons.delete_outline_rounded
                    : Icons.edit_location_alt_rounded,
                color: destructive
                    ? AppColors.error
                    : SoftMinimalismColors.accent,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTextStyles.headingMedium.copyWith(
                color: SoftMinimalismColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: SoftMinimalismColors.muted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SoftMinimalismColors.ink,
                      minimumSize: const Size.fromHeight(50),
                      side: const BorderSide(
                        color: SoftMinimalismColors.outline,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.full,
                      ),
                    ),
                    child: Text(cancelLabel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: destructive
                          ? AppColors.error
                          : SoftMinimalismColors.accent,
                      foregroundColor: AppColors.textOnAccent,
                      minimumSize: const Size.fromHeight(50),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.full,
                      ),
                    ),
                    child: Text(confirmLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}
