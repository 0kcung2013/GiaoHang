import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../../core/models/order_model.dart';
import '../../print_label/order_print_label_sheet.dart';
import '../../print_label/order_print_label_strings.dart';

const orderPrintLabelActionKey = Key('order-print-label-action');

class OrderPrintLabelAction extends StatelessWidget {
  const OrderPrintLabelAction({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: OrderPrintLabelStrings.actionDescription,
      child: Container(
        key: orderPrintLabelActionKey,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, Color(0xFF1A2D4A)],
          ),
          borderRadius: AppRadius.xl,
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: AppShadow.card,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.xl,
          child: InkWell(
            onTap: () =>
                showOrderPrintLabelSheet(context: context, order: order),
            borderRadius: AppRadius.xl,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md + 2,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: AppRadius.lg,
                      boxShadow: AppShadow.accentGlow,
                    ),
                    child: const Icon(
                      Icons.local_printshop_rounded,
                      color: AppColors.textOnAccent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                OrderPrintLabelStrings.actionTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: AppColors.textOnDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs + 2),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.22),
                                borderRadius: AppRadius.full,
                                border: Border.all(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              child: Text(
                                'A6 · QR',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.accentLight,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          OrderPrintLabelStrings.actionDescription,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textOnDark.withValues(alpha: 0.78),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: AppRadius.full,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          color: AppColors.textOnAccent,
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.textOnAccent,
                          size: 16,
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
    );
  }
}
