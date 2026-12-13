import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import 'order_label_barcode.dart';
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
    final weightLabel = _weightLabel(order);
    final createdLabel = _formatDate(order.createdAt);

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
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LabelHeader(
                        serviceLabel: OrderPrintLabelStrings.serviceLabel(
                          order.serviceType,
                        ),
                        createdLabel: createdLabel,
                      ),
                      const _LabelDivider(thick: true),
                      // 1D Barcode + Tracking code strip
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          children: [
                            OrderLabelBarcode(code: trackingCode, height: 28),
                            const SizedBox(height: 3),
                            Text(
                              trackingCode,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.mono.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _LabelDivider(),
                      // Sender (Pickup) compact box
                      _LabelBlock(
                        label: OrderPrintLabelStrings.pickupAddress,
                        value: _fallback(order.pickupAddress),
                        maxLines: 2,
                        compact: true,
                      ),
                      const _LabelDivider(dashed: true),
                      // Recipient (Delivery) prominent block
                      _LabelBlock(
                        label: OrderPrintLabelStrings.recipient,
                        value: _fallback(order.recipientName),
                        valueStyle: AppTextStyles.headingMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                        trailing: _fallback(order.recipientPhone),
                      ),
                      const SizedBox(height: 4),
                      _LabelBlock(
                        label: OrderPrintLabelStrings.deliveryAddress,
                        value: _fallback(order.deliveryAddress),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 6),
                      // High-contrast COD Collection Box
                      _CollectionBand(summary: summary),
                      const SizedBox(height: 6),
                      // Cargo details + Weight/Handling checkboxes
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.textPrimary,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _LabelBlock(
                                        label: OrderPrintLabelStrings.cargo,
                                        value: cargoNameOrFallback(order),
                                        maxLines: 2,
                                        compact: true,
                                      ),
                                      const SizedBox(height: 4),
                                      _LabelBlock(
                                        label: OrderPrintLabelStrings.note,
                                        value: _fallback(order.note),
                                        maxLines: 2,
                                        compact: true,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(width: 1, color: AppColors.textPrimary),
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _LabelBlock(
                                        label: OrderPrintLabelStrings.weight,
                                        value: weightLabel,
                                        maxLines: 1,
                                        compact: true,
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        OrderPrintLabelStrings.handling,
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.6,
                                            ),
                                      ),
                                      const SizedBox(height: 3),
                                      _CheckItem(
                                        checked: order.serviceType == 'fragile',
                                        label:
                                            OrderPrintLabelStrings.fragileFlag,
                                      ),
                                      const SizedBox(height: 2),
                                      _CheckItem(
                                        checked: order.serviceType == 'express',
                                        label:
                                            OrderPrintLabelStrings.expressFlag,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Footer: QR (if available) + Recipient Signature Box
                      SizedBox(
                        height: 82,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (qr != null) ...[
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.textPrimary,
                                    width: 1,
                                  ),
                                ),
                                child: SvgPicture.string(
                                  qr,
                                  key: orderShippingLabelQrKey,
                                  width: 74,
                                  height: 74,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.textPrimary,
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      OrderPrintLabelStrings.signatureTitle,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.textPrimary,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    Text(
                                      qr != null
                                          ? OrderPrintLabelStrings.scanCaption
                                          : OrderPrintLabelStrings
                                                .signatureHint,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                        fontSize: 8.5,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      height: 1,
                                      color: AppColors.border,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      OrderPrintLabelStrings.signatureHint,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                        fontSize: 8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
  const _LabelHeader({required this.serviceLabel, required this.createdLabel});

  final String serviceLabel;
  final String createdLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.textPrimary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(
            Icons.local_shipping_rounded,
            color: AppColors.bgCard,
            size: 17,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                OrderPrintLabelStrings.brand,
                style: AppTextStyles.headingMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  height: 1.05,
                ),
              ),
              Text(
                '${OrderPrintLabelStrings.labelTitle} · $createdLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.textPrimary,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            serviceLabel,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.bgCard,
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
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
    final hasCod = summary.amount > 0;
    final label = hasCod
        ? '${OrderPrintLabelStrings.collectOnDelivery} · ${summary.formattedAmount}'
        : OrderPrintLabelStrings.noCollection;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: hasCod ? AppColors.textPrimary : AppColors.bgCard,
        border: Border.all(color: AppColors.textPrimary, width: 1.8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.payments_outlined,
            color: hasCod ? AppColors.bgCard : AppColors.textPrimary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.labelLarge.copyWith(
                color: hasCod ? AppColors.bgCard : AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  const _CheckItem({required this.checked, required this.label});

  final bool checked;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: checked ? AppColors.textPrimary : AppColors.bgCard,
            border: Border.all(color: AppColors.textPrimary, width: 1),
          ),
          child: checked
              ? const Icon(Icons.check, size: 8, color: AppColors.bgCard)
              : null,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontSize: 9,
              fontWeight: checked ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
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
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style:
              valueStyle ??
              AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontSize: compact ? 9.5 : 11.5,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
        ),
        if (trailing != null) ...[
          const SizedBox(height: 1),
          Text(
            trailing!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.mono.copyWith(
              color: AppColors.textPrimary,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
  }
}

class _LabelDivider extends StatelessWidget {
  const _LabelDivider({this.thick = false, this.dashed = false});

  final bool thick;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: thick ? 1.8 : 1,
      margin: const EdgeInsets.symmetric(vertical: 5),
      color: dashed
          ? AppColors.textPrimary.withValues(alpha: 0.35)
          : AppColors.textPrimary,
    );
  }
}

String _weightLabel(OrderModel order) {
  final weight = order.itemWeightKg;
  if (weight == null || weight <= 0) return '—';
  final formatted = weight == weight.roundToDouble()
      ? weight.round().toString()
      : weight.toStringAsFixed(1);
  return '$formatted kg';
}

String _formatDate(DateTime dt) {
  final d = dt.day.toString().padLeft(2, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$d/$m/${dt.year} $h:$min';
}

String _fallback(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? OrderPrintLabelStrings.noData : text;
}
