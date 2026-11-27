import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';

class OrderConfirmationSubmitBar extends StatelessWidget {
  const OrderConfirmationSubmitBar({
    super.key,
    required this.isSubmitting,
    required this.onSubmit,
    this.idleLabel = 'Xác nhận đặt đơn',
    this.submittingLabel = 'Đang tạo đơn...',
    this.isEnabled = true,
  });

  final bool isSubmitting;
  final VoidCallback onSubmit;
  final String idleLabel;
  final String submittingLabel;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.md,
        AppSpacing.screenH,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        border: Border(
          top: BorderSide(
            color: SoftMinimalismColors.outline.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isSubmitting || !isEnabled ? null : onSubmit,
            icon: isSubmitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SoftMinimalismColors.muted,
                    ),
                  )
                : const Icon(Icons.check_circle_rounded, size: 20),
            label: Text(isSubmitting ? submittingLabel : idleLabel),
            style: FilledButton.styleFrom(
              backgroundColor: SoftMinimalismColors.accent,
              foregroundColor: SoftMinimalismColors.ink,
              disabledBackgroundColor: SoftMinimalismColors.outline,
              disabledForegroundColor: SoftMinimalismColors.muted,
              minimumSize: const Size.fromHeight(52),
              padding: const EdgeInsets.all(AppSpacing.md),
              textStyle: AppTextStyles.labelLarge,
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ),
    );
  }
}
