import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../widgets/driver_ui_tokens.dart';
import '../models/driver_late_delivery_notice.dart';

Future<void> showDriverLateDeliveryNoticeDialog(
  BuildContext context,
  DriverLateDeliveryNotice notice,
) => showDialog<void>(
  context: context,
  barrierColor: DriverColors.primary.withValues(alpha: 0.52),
  barrierDismissible: false,
  builder: (context) => DriverLateDeliveryNoticeDialog(notice: notice),
);

class DriverLateDeliveryNoticeDialog extends StatelessWidget {
  const DriverLateDeliveryNoticeDialog({super.key, required this.notice});

  final DriverLateDeliveryNotice notice;

  @override
  Widget build(BuildContext context) {
    final isLocked = notice.lockTriggered;
    final toneColor = isLocked ? DriverColors.error : DriverColors.accent;
    final toneInk = isLocked ? DriverColors.error : DriverColors.accentInk;
    final toneSurface = isLocked
        ? DriverColors.error.withValues(alpha: 0.08)
        : SoftMinimalismColors.accentTint;
    final filledSegments = notice.count.clamp(0, 3);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenH,
        vertical: AppSpacing.xl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl2),
            decoration: BoxDecoration(
              color: DriverColors.bgCard,
              borderRadius: DriverRadius.xl2,
              border: Border.all(color: SoftMinimalismColors.outline),
              boxShadow: AppShadow.elevated,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: toneSurface,
                    borderRadius: AppRadius.lg,
                    border: Border.all(
                      color: toneColor.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Icon(
                    isLocked
                        ? Icons.lock_clock_rounded
                        : Icons.timer_off_rounded,
                    color: isLocked ? DriverColors.error : DriverColors.accent,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  isLocked ? 'Tạm khóa nhận đơn' : 'Đơn này giao muộn',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: DriverColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    color: toneSurface,
                    borderRadius: AppRadius.xl,
                    border: Border.all(
                      color: toneColor.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          for (var index = 0; index < 3; index++) ...[
                            if (index > 0)
                              const SizedBox(width: AppSpacing.xs + 2),
                            Expanded(
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: index < filledSegments
                                      ? toneColor
                                      : toneColor.withValues(alpha: 0.18),
                                  borderRadius: AppRadius.full,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${notice.count}/3 đơn giao muộn',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.headingMedium.copyWith(
                          color: toneInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Trong 2 giờ gần nhất',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: DriverColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  isLocked
                      ? 'Bạn bị khóa nhận đơn mới 30 phút. Hết thời gian sẽ tự mở lại.'
                      : notice.count >= 3
                      ? 'Đã đạt ngưỡng 3 đơn muộn trong 2 giờ. Thời hạn khóa nhận đơn hiện tại vẫn giữ nguyên.'
                      : 'Thêm ${3 - notice.count} đơn giao muộn trong cùng khoảng 2 giờ sẽ bị khóa nhận đơn mới 30 phút.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: DriverColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                if (isLocked) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      color: DriverColors.bgWarm,
                      borderRadius: AppRadius.md,
                      border: Border.all(color: DriverColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.local_shipping_outlined,
                          size: 16,
                          color: DriverColors.info,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            'Đơn đang giao vẫn tiếp tục.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: DriverColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: DriverColors.accent,
                      foregroundColor: DriverColors.bgCard,
                      minimumSize: const Size(48, 50),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      textStyle: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: DriverRadius.full,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Đã hiểu'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
