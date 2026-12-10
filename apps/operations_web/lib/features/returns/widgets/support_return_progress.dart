import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/widgets/support_work_theme.dart';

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
    final item = mission;
    final label = switch (item?.status) {
      OrderReturnStatus.approved => 'Đã gửi lệnh cho tài xế',
      OrderReturnStatus.returning => 'Tài xế đang di chuyển về điểm hoàn',
      OrderReturnStatus.returned => 'Đã hoàn hàng và lưu bằng chứng',
      OrderReturnStatus.cancelled => 'Đã hủy hoàn để giao lại cho khách',
      null => 'Đang đồng bộ nhiệm vụ hoàn đơn',
    };
    final (Color accent, Color background, Color borderColor) =
        switch (item?.status) {
          OrderReturnStatus.returned => (
            SupportWorkColors.success,
            SupportWorkColors.successSoft,
            SupportWorkColors.successBorder,
          ),
          OrderReturnStatus.cancelled => (
            SupportWorkColors.error,
            SupportWorkColors.errorSoft,
            SupportWorkColors.errorBorder,
          ),
          OrderReturnStatus.approved ||
          OrderReturnStatus.returning ||
          null => (
            SupportWorkColors.cyan,
            SupportWorkColors.cyanSoft,
            SupportWorkColors.cyanBorder,
          ),
        };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.route_rounded, color: accent, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    color: SupportWorkColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item?.destinationAddress ??
                      fallbackInstruction ??
                      'Vui lòng chờ dữ liệu realtime.',
                  style: SupportWorkText.sans(
                    fontSize: 12.5,
                    color: SupportWorkColors.textSecondary,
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
