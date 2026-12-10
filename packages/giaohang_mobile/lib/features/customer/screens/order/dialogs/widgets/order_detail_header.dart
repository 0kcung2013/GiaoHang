import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../../core/models/order_model.dart';
import '../../../../../../core/utils/order_cargo_utils.dart';
import '../../order_helpers.dart';
import '../../widgets/order_card_image.dart';
import '../order_detail_strings.dart';

const orderDetailSummaryKey = Key('order-detail-summary');
const orderDetailCargoKey = Key('order-detail-cargo');

class OrderDetailSheetHeader extends StatelessWidget {
  const OrderDetailSheetHeader({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            OrderDetailStrings.screenTitle,
            style: AppTextStyles.headingMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton(
          onPressed: onClose,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(Icons.close_rounded, size: 22),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.bgCard,
            foregroundColor: AppColors.primary,
            minimumSize: const Size(48, 48),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
      ],
    );
  }
}

class OrderDetailSummaryCard extends StatelessWidget {
  const OrderDetailSummaryCard({
    super.key,
    required this.order,
    required this.status,
  });

  final OrderModel order;
  final OrderStatusView status;

  @override
  Widget build(BuildContext context) {
    final deliveredAt = order.actualDeliveredAt;
    final trackingCode = order.trackingCode.trim();
    final displayId = trackingCode.isNotEmpty
        ? trackingCode
        : '#${order.id.substring(0, order.id.length >= 8 ? 8 : order.id.length)}';

    return Container(
      key: orderDetailSummaryKey,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: AppRadius.xl,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.md,
                ),
                child: Icon(status.icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: AppTextStyles.headingLarge.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      displayId,
                      style: AppTextStyles.mono.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      order.status == 'delivered' && deliveredAt != null
                          ? OrderDetailStrings.deliveredOn(
                              formatOrderDateTime(deliveredAt),
                            )
                          : formatOrderDateTime(order.createdAt),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (trackingCode.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                _CopyOrderCodeButton(
                  key: ValueKey(trackingCode),
                  trackingCode: trackingCode,
                ),
              ],
            ],
          ),
          if (order.status != 'delivered' &&
              order.status != 'cancelled' &&
              order.deliveryAddress.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: AppColors.accent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    order.deliveryAddress,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  OrderDetailStrings.total,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  formatOrderMoney(order.totalPrice ?? order.deliveryFee),
                  textAlign: TextAlign.end,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if ((order.statusNote ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: AppColors.accentLight,
                borderRadius: AppRadius.md,
              ),
              child: Text(
                order.statusNote!.trim(),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CopyOrderCodeButton extends StatefulWidget {
  const _CopyOrderCodeButton({super.key, required this.trackingCode});

  final String trackingCode;

  @override
  State<_CopyOrderCodeButton> createState() => _CopyOrderCodeButtonState();
}

class _CopyOrderCodeButtonState extends State<_CopyOrderCodeButton> {
  Timer? _resetFeedback;
  bool _copied = false;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.trackingCode));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(OrderDetailStrings.copyOrderCodeFailed)),
        );
      }
      return;
    }
    if (!mounted) return;
    _resetFeedback?.cancel();
    setState(() => _copied = true);
    _resetFeedback = Timer(const Duration(seconds: 2), () {
      setState(() => _copied = false);
    });
  }

  @override
  void dispose() {
    _resetFeedback?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: _copied,
    child: IconButton(
      onPressed: _copy,
      tooltip: _copied
          ? OrderDetailStrings.orderCodeCopied
          : OrderDetailStrings.copyOrderCode,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.bgCard,
        foregroundColor: AppColors.primary,
        minimumSize: const Size.square(48),
        side: const BorderSide(color: AppColors.border),
      ),
      icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 18),
    ),
  );
}

class OrderDetailCargoCard extends StatelessWidget {
  const OrderDetailCargoCard({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final description = order.itemDescription?.trim();

    return Container(
      key: orderDetailCargoKey,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: AppRadius.xl,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            OrderDetailStrings.cargoTitle,
            style: AppTextStyles.labelLarge.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrderCardImage(
                imageUrl: order.itemImageUrl,
                category: order.itemCategory,
                size: 104,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cargoNameOrFallback(order),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headingSmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: AppRadius.full,
                      ),
                      child: Text(
                        cargoCategoryLabel(order.itemCategory).toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    if (description != null && description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String formatOrderMoney(double amount) {
  if (amount <= 0) return OrderDetailStrings.noFee;
  final value = amount
      .toStringAsFixed(0)
      .replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (match) => '${match[1]}.',
      );
  return '$value\u0111';
}
