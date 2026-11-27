import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../finance/models/driver_goods_deposit.dart';
import '../../../finance/widgets/driver_goods_deposit_panel.dart';

Future<void> showDriverDeliverySuccessDialog(
  BuildContext context, {
  DriverGoodsDeposit? goodsDeposit,
  bool expectsGoodsDeposit = false,
  int? driverNetEarning,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      backgroundColor: DriverColors.bgCard,
      shape: RoundedRectangleBorder(borderRadius: DriverRadius.xl),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: DriverColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: DriverColors.success,
                  size: 44,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Giao hàng thành công!',
                textAlign: TextAlign.center,
                style: AppTextStyles.headingSmall.copyWith(
                  color: DriverColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Đơn hàng đã được bàn giao và ghi nhận hoàn tất.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: DriverColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (expectsGoodsDeposit) ...[
                if (goodsDeposit != null)
                  DriverGoodsDepositPanel(
                    deposit: goodsDeposit,
                    receiverCollectionAmount: 0,
                    driverNetEarning: driverNetEarning ?? 0,
                  )
                else
                  Text(
                    DriverGoodsDepositText.unverified,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall,
                  ),
                const SizedBox(height: AppSpacing.xl),
              ],
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.done_all_rounded, size: 20),
                  label: const Text('Hoàn tất'),
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverColors.success,
                    foregroundColor: DriverColors.textOnAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: DriverRadius.full,
                    ),
                    textStyle: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
