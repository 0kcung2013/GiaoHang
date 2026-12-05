import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../finance/widgets/driver_goods_deposit_panel.dart';
import '../utils/driver_home_formatters.dart';
import 'driver_order_card_components.dart';

class DriverDashboardOrderCard extends StatelessWidget {
  const DriverDashboardOrderCard({
    super.key,
    required this.order,
    required this.onContinue,
    this.monitoring,
    this.cancellationAction,
  });

  final OrderModel order;
  final VoidCallback onContinue;
  final Widget? monitoring;
  final Widget? cancellationAction;

  static const _pickup = 'Điểm lấy hàng';
  static const _delivery = 'Điểm giao hàng';
  static const _walletAdvance = 'Ứng từ ví';
  static const _earnings = 'Thực nhận';
  static const _fragile = 'Hàng dễ vỡ';
  static const _compactViewportHeight = 520.0;

  @override
  Widget build(BuildContext context) {
    final delivery = order.status == 'delivering';
    final pickup = order.status == 'assigned' || order.status == 'picking_up';
    final returning =
        order.status == 'return_approved' || order.status == 'returning';
    final address = delivery ? order.deliveryAddress : order.pickupAddress;
    final fragile =
        order.itemCategory == 'fragile' || order.serviceType == 'fragile';
    final handlingNote = order.itemDescription?.trim() ?? '';
    final handlingText =
        handlingNote.toLowerCase().startsWith(_fragile.toLowerCase())
        ? handlingNote
        : joinNonEmpty([_fragile, handlingNote]);
    final collectionLabel = delivery
        ? DriverGoodsDepositText.collect
        : order.requiresPaidGoodsDeposit
        ? DriverGoodsDepositText.deposit
        : _walletAdvance;
    final collectionAmount = delivery
        ? order.receiverCollectionAmount
        : order.driverAdvanceAmount;
    final media = MediaQuery.of(context);
    final textScale = media.textScaler.scale(16) / 16;
    final earlyAction =
        (delivery || pickup) &&
        (media.size.height - media.padding.vertical) / textScale <
            _compactViewportHeight;
    final continueButton = DriverContinueDeliveryButton(
      status: order.status,
      onTap: onContinue,
      prominent: true,
    );

    return Material(
      color: DriverColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: DriverRadius.xl,
        side: BorderSide(color: DriverColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onContinue,
        excludeFromSemantics: true,
        canRequestFocus: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _OrderHeader(order: order),
              if (returning && order.pickupAddress.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Điểm hoàn trả',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  order.pickupAddress,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: DriverColors.primary,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
              if (delivery || pickup) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  delivery ? _delivery : _pickup,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  address,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: DriverColors.primary,
                    height: 1.35,
                  ),
                ),
                if (earlyAction) ...[
                  const SizedBox(height: AppSpacing.md),
                  continueButton,
                ],
                if (fragile) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: DriverColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          handlingText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: DriverColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: const BoxDecoration(
                    color: DriverColors.bgLight,
                    borderRadius: DriverRadius.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Amount(
                          label: collectionLabel,
                          amount: collectionAmount,
                          prominent: true,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _Amount(
                          label: _earnings,
                          amount: order.driverNetEarning,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!earlyAction) ...[
                const SizedBox(height: AppSpacing.md),
                continueButton,
              ],
              if (monitoring != null) ...[
                const SizedBox(height: AppSpacing.md),
                monitoring!,
              ],
              if (cancellationAction != null) ...[
                const SizedBox(height: AppSpacing.sm),
                cancellationAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderHeader extends StatelessWidget {
  const _OrderHeader({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: statusColor(order.status).withValues(alpha: 0.12),
            borderRadius: DriverRadius.sm,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              statusLabel(order.status),
              style: AppTextStyles.labelMedium.copyWith(
                color: DriverColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        Text(
          displayOrderCode(order),
          style: AppTextStyles.mono.copyWith(color: DriverColors.textSecondary),
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.amount,
    this.prominent = false,
  });

  final String label;
  final int amount;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: DriverColors.textSecondary,
            height: 1.2,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatVnd(amount),
            style: AppTextStyles.headingMedium.copyWith(
              color: DriverColors.primary,
              fontWeight: prominent ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
