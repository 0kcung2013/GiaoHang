import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show formatCargoWeightKg;

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import '../../../../../core/widgets/cargo_pricing_summary.dart';
import '../../../../../core/widgets/stored_media_image.dart';
import '../../../finance/models/driver_goods_deposit.dart';
import '../../../finance/widgets/driver_goods_deposit_panel.dart';
import '../../../finance/widgets/driver_goods_deposit_region.dart';
import '../../home/utils/driver_home_formatters.dart';
import '../../home/widgets/driver_order_offer_summary.dart';
import '../../widgets/driver_stitch_style.dart';
import '../../widgets/driver_ui_tokens.dart';

const _stitchCardShadow = <BoxShadow>[
  BoxShadow(color: Color(0x0A0B1C30), blurRadius: 14, offset: Offset(0, 4)),
];

/// Thẻ tóm tắt mã đơn và trạng thái hoạt động trực tiếp.
class DriverOrderSnapshotCard extends StatelessWidget {
  const DriverOrderSnapshotCard({
    required this.order,
    this.pickupConfirmed = false,
    super.key,
  });

  final OrderModel order;
  final bool pickupConfirmed;

  @override
  Widget build(BuildContext context) {
    final statusSpec = _resolveOrderStatus(order.status, pickupConfirmed);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        boxShadow: _stitchCardShadow,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Mã đơn:',
                style: AppTextStyles.labelMedium.copyWith(
                  color: DriverColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  displayOrderCode(order),
                  style: AppTextStyles.headingSmall.copyWith(
                    color: DriverColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: DriverColors.bgWarm,
              borderRadius: DriverRadius.full,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusSpec.dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    statusSpec.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: statusSpec.textColor,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ({String label, Color dotColor, Color textColor}) _resolveOrderStatus(
    String status,
    bool pickedUp,
  ) {
    if (status == 'picking_up' && pickedUp) {
      return (
        label: 'Đã lấy hàng',
        dotColor: const Color(0xFF00B07A),
        textColor: DriverColors.success,
      );
    }
    return switch (status) {
      'assigned' => (
        label: 'Đã nhận đơn',
        dotColor: DriverColors.accent,
        textColor: DriverColors.accentInk,
      ),
      'picking_up' => (
        label: 'Đang lấy hàng',
        dotColor: DriverColors.accent,
        textColor: DriverColors.accentInk,
      ),
      'delivering' => (
        label: 'Đang giao',
        dotColor: const Color(0xFF00B07A),
        textColor: DriverColors.success,
      ),
      'delivered' => (
        label: 'Hoàn tất',
        dotColor: const Color(0xFF00B07A),
        textColor: DriverColors.success,
      ),
      'risk_hold' => (
        label: 'Tạm giữ sự cố',
        dotColor: DriverColors.error,
        textColor: DriverColors.error,
      ),
      _ => (
        label: 'Đang xử lý',
        dotColor: DriverColors.info,
        textColor: DriverColors.textPrimary,
      ),
    };
  }
}

/// Thẻ lộ trình di chuyển 2 điểm lấy và giao hàng.
class DriverOrderWaypointCard extends StatelessWidget {
  const DriverOrderWaypointCard({
    required this.order,
    this.pickupConfirmed = false,
    super.key,
  });

  final OrderModel order;
  final bool pickupConfirmed;

  bool get _hasPickedUp =>
      pickupConfirmed ||
      order.actualPickedUpAt != null ||
      order.status == 'delivering' ||
      order.status == 'delivered';

  @override
  Widget build(BuildContext context) {
    final pickedUp = _hasPickedUp;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        boxShadow: _stitchCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lộ trình di chuyển',
            style: AppTextStyles.labelLarge.copyWith(
              color: DriverColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _WaypointStopRow(
            icon: Icons.radio_button_checked_rounded,
            badgeColor: DriverColors.accentLight,
            iconColor: DriverColors.accentInk,
            eyebrow: pickedUp ? 'ĐIỂM LẤY HÀNG (ĐÃ LẤY)' : 'ĐIỂM LẤY HÀNG',
            eyebrowColor: pickedUp
                ? DriverColors.textSecondary
                : DriverColors.accentInk,
            pillLabel: !pickedUp ? 'Đích đến' : null,
            pillColor: DriverColors.accentInk,
            address: order.pickupAddress,
            connectsBelow: true,
          ),
          _WaypointStopRow(
            icon: Icons.location_on_rounded,
            badgeColor: const Color(0xFFD1FAE5),
            iconColor: DriverColors.success,
            eyebrow: 'ĐIỂM GIAO HÀNG',
            eyebrowColor: DriverColors.success,
            pillLabel: pickedUp ? 'Đích đến' : null,
            pillColor: DriverColors.success,
            address: order.deliveryAddress,
            connectsBelow: false,
          ),
        ],
      ),
    );
  }
}

class _WaypointStopRow extends StatelessWidget {
  const _WaypointStopRow({
    required this.icon,
    required this.badgeColor,
    required this.iconColor,
    required this.eyebrow,
    required this.eyebrowColor,
    required this.address,
    required this.connectsBelow,
    this.pillLabel,
    this.pillColor,
  });

  final IconData icon;
  final Color badgeColor;
  final Color iconColor;
  final String eyebrow;
  final Color eyebrowColor;
  final String address;
  final bool connectsBelow;
  final String? pillLabel;
  final Color? pillColor;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 16, color: iconColor),
                ),
                if (connectsBelow)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: DriverStitchStyle.plate,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: connectsBelow ? 18 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        eyebrow,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: eyebrowColor,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                      if (pillLabel != null && pillColor != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: pillColor!.withValues(alpha: 0.12),
                            borderRadius: DriverRadius.full,
                          ),
                          child: Text(
                            pillLabel!,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10,
                              color: pillColor,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    address,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: DriverColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ kiện hàng & lưu ý giao nhận nổi bật.
class DriverOrderPackageNoteCard extends StatelessWidget {
  const DriverOrderPackageNoteCard({required this.order, super.key});

  final OrderModel order;

  Widget _photo(String url) => StoredMediaImage(
    storedValue: url,
    fit: BoxFit.cover,
    fallback: const Icon(
      Icons.broken_image_rounded,
      color: DriverColors.textSecondary,
      size: 28,
    ),
  );

  void _openPhoto(BuildContext context, String url) => showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: DriverColors.primary,
      child: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              child: Center(
                child: StoredMediaImage(
                  storedValue: url,
                  fit: BoxFit.contain,
                  fallback: const Icon(
                    Icons.broken_image_rounded,
                    color: DriverColors.textOnDark,
                    size: 36,
                  ),
                ),
              ),
            ),
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.sm,
              child: IconButton(
                tooltip: DriverOrderPresentationStrings.closePhoto,
                color: DriverColors.textOnDark,
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hasCargo = hasCargoInfo(order);
    final imageUrl = order.itemImageUrl?.trim() ?? '';
    final hasPhoto = imageUrl.isNotEmpty;
    final categoryText = order.itemCategory?.trim().isNotEmpty == true
        ? cargoCategoryLabel(order.itemCategory)
        : 'Loại mặt hàng';
    final noteText = order.note?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        boxShadow: _stitchCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kiện hàng & Lưu ý giao nhận',
            style: AppTextStyles.labelLarge.copyWith(
              color: DriverColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: DriverColors.bgWarm,
              borderRadius: BorderRadius.circular(18),
            ),
            child: !hasCargo
                ? Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: DriverColors.bgCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: DriverColors.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          DriverOrderPresentationStrings.emptyCargo,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: DriverColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasPhoto)
                            Semantics(
                              label: DriverOrderPresentationStrings.viewPhoto,
                              button: true,
                              child: Material(
                                color: DriverColors.bgCard,
                                borderRadius: BorderRadius.circular(14),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => _openPhoto(context, imageUrl),
                                  child: SizedBox(
                                    width: 64,
                                    height: 64,
                                    child: _photo(imageUrl),
                                  ),
                                ),
                              ),
                            )
                          else
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: DriverColors.bgCard,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.description_outlined,
                                color: DriverColors.accent,
                                size: 22,
                              ),
                            ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      categoryText,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: DriverColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: DriverColors.bgCard,
                                        borderRadius: DriverRadius.full,
                                      ),
                                      child: Text(
                                        formatCargoWeightKg(order.itemWeightKg),
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: DriverColors.textSecondary,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cargoNameOrFallback(order),
                                  style: AppTextStyles.bodyLarge.copyWith(
                                    color: DriverColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (order.cargoDetails != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        CargoPricingSummary(
                          details: order.cargoDetails!,
                          policy: order.businessPolicy,
                        ),
                      ],
                      if (order.itemDescription?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          order.itemDescription!.trim(),
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: DriverColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          if (noteText.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: DriverColors.accentLight.withValues(alpha: 0.36),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.campaign_rounded,
                      size: 20,
                      color: DriverColors.accentInk,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GHI CHÚ CỦA KHÁCH HÀNG',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: DriverColors.accentInk,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          noteText,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: DriverColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Hai lối vào liên lạc và hỗ trợ trong chi tiết đơn.
class DriverOrderQuickActionsCard extends StatelessWidget {
  const DriverOrderQuickActionsCard({this.onCall, this.onSupport, super.key});

  final VoidCallback? onCall;
  final VoidCallback? onSupport;

  @override
  Widget build(BuildContext context) {
    final items = <_QuickActionData>[
      _QuickActionData(
        key: const Key('driver-detail-call-action'),
        icon: Icons.call_rounded,
        label: 'Gọi điện',
        circleBg: const Color(0xFFD1FAE5),
        iconColor: DriverColors.success,
        onTap: onCall,
      ),
      _QuickActionData(
        key: const Key('driver-detail-support-action'),
        icon: Icons.headset_mic_rounded,
        label: 'Hỗ trợ',
        circleBg: DriverColors.bgCard,
        iconColor: DriverColors.textSecondary,
        elevatedCircle: true,
        onTap: onSupport,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        boxShadow: _stitchCardShadow,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          for (final item in items)
            Expanded(child: _QuickActionTile(data: item)),
        ],
      ),
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.key,
    required this.icon,
    required this.label,
    required this.circleBg,
    required this.iconColor,
    this.elevatedCircle = false,
    this.onTap,
  });

  final Key key;
  final IconData icon;
  final String label;
  final Color circleBg;
  final Color iconColor;
  final bool elevatedCircle;
  final VoidCallback? onTap;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.data});

  final _QuickActionData data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DriverColors.bgWarm,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: data.key,
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: data.circleBg,
                  shape: BoxShape.circle,
                  boxShadow: data.elevatedCircle ? AppShadow.subtle : null,
                ),
                child: Icon(data.icon, size: 20, color: data.iconColor),
              ),
              const SizedBox(height: 6),
              Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  color: DriverColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thẻ bảng kê tài chính đơn hàng theo phong cách Stitch.
class DriverOrderDetailFinanceCard extends StatelessWidget {
  const DriverOrderDetailFinanceCard({
    required this.order,
    this.goodsDeposit,
    super.key,
  });

  final OrderModel order;
  final DriverGoodsDeposit? goodsDeposit;

  @override
  Widget build(BuildContext context) {
    if (goodsDeposit != null) {
      return DriverGoodsDepositPanel(
        deposit: goodsDeposit!,
        receiverCollectionAmount: order.receiverCollectionAmount,
        driverNetEarning: order.driverNetEarning,
      );
    }
    if (order.requiresPaidGoodsDeposit && order.driverId != null) {
      return DriverGoodsDepositRegion(order: order);
    }

    final paymentBadge = order.paymentMethod == 'wallet'
        ? 'Ví điện tử / Ví tài xế'
        : 'Tiền mặt / Ví tài xế';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        boxShadow: _stitchCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                'Bảng kê tài chính đơn hàng',
                style: AppTextStyles.labelLarge.copyWith(
                  color: DriverColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                paymentBadge,
                style: AppTextStyles.labelSmall.copyWith(
                  color: DriverColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _FinanceLineItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Ứng ví mua hàng:',
            value: formatVnd(order.driverAdvanceAmount),
            valueStyle: AppTextStyles.bodyLarge.copyWith(
              color: DriverColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _FinanceLineItem(
            icon: Icons.payments_outlined,
            label: 'Thu người nhận (COD):',
            value: formatVnd(order.receiverCollectionAmount),
            valueStyle: AppTextStyles.headingSmall.copyWith(
              color: DriverColors.accent,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: DriverColors.bgWarm,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: 6,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'THU NHẬP TÀI XẾ',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: DriverColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Thực nhận sau chuyến',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: DriverColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Text(
                  '+${formatVnd(order.driverNetEarning)}',
                  style: AppTextStyles.headingMedium.copyWith(
                    color: DriverColors.success,
                    fontWeight: FontWeight.w800,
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

class _FinanceLineItem extends StatelessWidget {
  const _FinanceLineItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueStyle,
  });

  final IconData icon;
  final String label;
  final String value;
  final TextStyle valueStyle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: DriverColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: DriverColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        Text(value, style: valueStyle),
      ],
    );
  }
}
