import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import 'order_label_summary.dart';
import 'order_print_label_strings.dart';

const orderShippingLabelKey = Key('order-shipping-label');
const orderShippingLabelQrKey = Key('order-shipping-label-qr');

class OrderShippingLabel extends StatelessWidget {
  const OrderShippingLabel({super.key, required this.order, this.qrSvg});

  final OrderModel order;
  final String? qrSvg;

  @override
  Widget build(BuildContext context) {
    final summary = OrderLabelSummary.fromOrder(order);
    final trackingCode = summary.code;
    final qr = qrSvg;

    return Semantics(
      label:
          '${OrderPrintLabelStrings.previewSemantics}, mã $trackingCode, '
          'giao cho ${_fallback(order.recipientName)}',
      child: AspectRatio(
        aspectRatio: 105 / 148,
        child: Container(
          key: orderShippingLabelKey,
          color: AppColors.bgCard,
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(
              width: 360,
              height: 360 * 148 / 105,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  border: Border.all(color: AppColors.textPrimary, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LabelHeader(
                        trackingCode: trackingCode,
                        serviceLabel: OrderPrintLabelStrings.serviceLabel(
                          order.serviceType,
                        ),
                      ),
                      const _LabelDivider(),
                      _LabelBlock(
                        label: OrderPrintLabelStrings.recipient,
                        value: _fallback(order.recipientName),
                        valueStyle: AppTextStyles.headingMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                        trailing: _fallback(order.recipientPhone),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _LabelBlock(
                        label: OrderPrintLabelStrings.deliveryAddress,
                        value: _fallback(order.deliveryAddress),
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _LabelBlock(
                        label: OrderPrintLabelStrings.pickupAddress,
                        value: _fallback(order.pickupAddress),
                        maxLines: 2,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _CollectionBand(summary: summary),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _LabelBlock(
                                label: OrderPrintLabelStrings.cargo,
                                value: cargoNameOrFallback(order),
                                maxLines: 2,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _LabelBlock(
                                label: OrderPrintLabelStrings.note,
                                value: _fallback(order.note),
                                maxLines: 3,
                                compact: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (qr != null) ...[
                        const _LabelDivider(),
                        Row(
                          children: [
                            SvgPicture.string(
                              qr,
                              key: orderShippingLabelQrKey,
                              width: 102,
                              height: 102,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                OrderPrintLabelStrings.scanCaption,
                                style: AppTextStyles.labelMedium,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LabelHeader extends StatelessWidget {
  const _LabelHeader({required this.trackingCode, required this.serviceLabel});

  final String trackingCode;
  final String serviceLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                OrderPrintLabelStrings.brand,
                style: AppTextStyles.headingMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                trackingCode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              OrderPrintLabelStrings.labelTitle,
              style: AppTextStyles.labelSmall,
            ),
            Text(serviceLabel, style: AppTextStyles.labelSmall),
          ],
        ),
      ],
    );
  }
}

class _CollectionBand extends StatelessWidget {
  const _CollectionBand({required this.summary});

  final OrderLabelSummary summary;

  @override
  Widget build(BuildContext context) {
    final label = summary.amount > 0
        ? '${OrderPrintLabelStrings.collectOnDelivery} · ${summary.formattedAmount}'
        : OrderPrintLabelStrings.noCollection;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.textPrimary, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: AppColors.textPrimary,
            size: 19,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelBlock extends StatelessWidget {
  const _LabelBlock({
    required this.label,
    required this.value,
    this.trailing,
    this.maxLines = 2,
    this.compact = false,
    this.valueStyle,
  });

  final String label;
  final String value;
  final String? trailing;
  final int maxLines;
  final bool compact;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style:
              valueStyle ??
              AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontSize: compact ? 10 : 12,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
        ),
        if (trailing != null) ...[
          const SizedBox(height: 2),
          Text(
            trailing!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.mono.copyWith(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}

class _LabelDivider extends StatelessWidget {
  const _LabelDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      color: AppColors.textPrimary,
    );
  }
}

String _fallback(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? OrderPrintLabelStrings.noData : text;
}
