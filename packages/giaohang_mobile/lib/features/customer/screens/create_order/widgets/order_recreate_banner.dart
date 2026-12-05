import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/utils/money_formatter.dart';
import '../utils/order_form_data.dart';

const orderRecreateBannerKey = Key('order-recreate-banner');

class OrderRecreateBanner extends StatelessWidget {
  const OrderRecreateBanner({super.key, required this.data});

  final OrderFormData data;

  @override
  Widget build(BuildContext context) {
    final sourceCode = data.sourceTrackingCode?.trim() ?? '';
    if (sourceCode.isEmpty) return const SizedBox.shrink();

    final prevFee = data.previousDeliveryFee?.round();
    final currentFee = data.deliveryFee.round();
    final feeChanged = prevFee != null && prevFee > 0 && prevFee != currentFee;

    return Container(
      key: orderRecreateBannerKey,
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: SoftMinimalismColors.tint,
        borderRadius: SoftMinimalismRadius.card,
        border: Border.all(color: SoftMinimalismColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: SoftMinimalismColors.accentTint,
              borderRadius: AppRadius.md,
            ),
            child: const Icon(
              Icons.replay_rounded,
              color: SoftMinimalismColors.accentInk,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tạo lại từ đơn $sourceCode (đã hủy)',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: SoftMinimalismColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Kiểm tra hoặc chỉnh sửa từng mục trước khi xác nhận đặt đơn mới.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: SoftMinimalismColors.muted,
                    height: 1.4,
                  ),
                ),
                if (feeChanged) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: const BoxDecoration(
                      color: SoftMinimalismColors.accentTint,
                      borderRadius: AppRadius.full,
                    ),
                    child: Text(
                      'Phí giao cập nhật: ${formatVnd(prevFee)} → ${formatVnd(currentFee)}',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: SoftMinimalismColors.accentInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
