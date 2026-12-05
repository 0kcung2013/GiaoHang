import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_reviews/twin/review_hud_theme.dart';

class SupportReturnProgress extends StatelessWidget {
  const SupportReturnProgress({
    required this.mission,
    this.fallbackInstruction,
    super.key,
  });

  final OrderReturn? mission;
  final String? fallbackInstruction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final item = mission;
    final label = switch (item?.status) {
      OrderReturnStatus.approved => 'Đã gửi lệnh cho tài xế',
      OrderReturnStatus.returning => 'Tài xế đang di chuyển về điểm hoàn',
      OrderReturnStatus.returned => 'Đã hoàn hàng và lưu bằng chứng',
      OrderReturnStatus.cancelled => 'Đã hủy hoàn để giao lại cho khách',
      null => 'Đang đồng bộ nhiệm vụ hoàn đơn',
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? ReviewHudColors.cyan.withValues(alpha: 0.12)
            : AppColors.accentLight,
        borderRadius: AppRadius.md,
        border: isDark ? Border.all(color: ReviewHudColors.border) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.route_rounded,
            color: isDark ? ReviewHudColors.cyan : AppColors.accent,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item?.destinationAddress ??
                      fallbackInstruction ??
                      'Vui lòng chờ dữ liệu realtime.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? ReviewHudColors.textSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
