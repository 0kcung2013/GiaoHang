import 'package:flutter/material.dart';
import '../theme/mobile_ui_style.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../models/order_model.dart';
import '../utils/order_cargo_utils.dart';
import 'stored_media_image.dart';
import 'cargo_pricing_summary.dart';

class OrderCargoInfoBlock extends StatelessWidget {
  const OrderCargoInfoBlock({
    super.key,
    required this.order,
    this.compact = false,
    this.showEmptyState = false,
  });

  final OrderModel order;
  final bool compact;
  final bool showEmptyState;

  @override
  Widget build(BuildContext context) {
    if (!hasCargoInfo(order) && !showEmptyState) {
      return const SizedBox.shrink();
    }

    final imageUrl = order.itemImageUrl?.trim();
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;

    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: compact
            ? MobileUiStyle.of(context).bgLight
            : MobileUiStyle.of(context).bgCard,
        borderRadius: MobileUiStyle.of(context).radius.lg,
        border: Border.all(color: MobileUiStyle.of(context).border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CargoImage(url: hasImage ? imageUrl : null, compact: compact),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cargoNameOrFallback(order),
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (compact
                              ? AppTextStyles.labelMedium
                              : AppTextStyles.labelLarge)
                          .copyWith(
                            color: MobileUiStyle.of(context).textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  cargoCategoryLabel(order.itemCategory),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: MobileUiStyle.of(context).accentInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (order.cargoDetails != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  CargoPricingSummary(
                    details: order.cargoDetails!,
                    policy: order.businessPolicy,
                  ),
                ],
                if ((order.itemDescription ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    order.itemDescription!.trim(),
                    maxLines: compact ? 1 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: MobileUiStyle.of(context).textSecondary,
                      height: 1.35,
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

class _CargoImage extends StatelessWidget {
  const _CargoImage({required this.url, required this.compact});

  final String? url;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 48.0 : 72.0;
    final imageUrl = url;

    return ClipRRect(
      borderRadius: MobileUiStyle.of(context).radius.md,
      child: Container(
        width: size,
        height: size,
        color: MobileUiStyle.of(context).accentLight,
        child: imageUrl == null
            ? Icon(
                Icons.inventory_2_rounded,
                color: MobileUiStyle.of(context).accent,
                size: 24,
              )
            : StoredMediaImage(
                storedValue: imageUrl,
                fit: BoxFit.cover,
                fallback: Icon(
                  Icons.broken_image_rounded,
                  color: MobileUiStyle.of(context).textMuted,
                  size: 24,
                ),
              ),
      ),
    );
  }
}
