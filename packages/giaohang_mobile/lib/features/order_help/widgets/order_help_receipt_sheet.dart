import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/order_help_receipt.dart';
import '../order_help_strings.dart';

Future<void> showOrderHelpReceiptSheet(
  BuildContext context,
  OrderHelpReceipt receipt,
) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: MobileUiStyle.of(context).primary.withValues(alpha: 0.42),
    builder: (_) => _OrderHelpReceiptSheet(receipt: receipt),
  );
}

class _OrderHelpReceiptSheet extends StatelessWidget {
  const _OrderHelpReceiptSheet({required this.receipt});

  final OrderHelpReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final typeLabel = receipt.type == OrderHelpRecordType.riskReport
        ? 'Báo cáo sự cố'
        : 'Yêu cầu hỗ trợ';
    final shortId = receipt.id.length <= 8
        ? receipt.id.toUpperCase()
        : receipt.id.substring(0, 8).toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppShadow.elevated,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: receipt.created
                      ? MobileUiStyle.of(context).success.withValues(alpha: 0.1)
                      : MobileUiStyle.of(context).info.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  receipt.created
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,
                  color: receipt.created
                      ? MobileUiStyle.of(context).success
                      : MobileUiStyle.of(context).info,
                  size: 34,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                receipt.created
                    ? OrderHelpStrings.receiptCreated
                    : OrderHelpStrings.receiptExisting,
                textAlign: TextAlign.center,
                style: AppTextStyles.headingLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '$typeLabel #$shortId',
                style: AppTextStyles.mono.copyWith(
                  color: MobileUiStyle.of(context).primary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: MobileUiStyle.of(context).bgLight,
                  borderRadius: MobileUiStyle.of(context).radius.md,
                  border: Border.all(color: MobileUiStyle.of(context).border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.support_agent_rounded,
                      color: MobileUiStyle.of(context).info,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        OrderHelpStrings.receiptHint,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: MobileUiStyle.of(context).textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: MobileUiStyle.of(context).primary,
                  foregroundColor: MobileUiStyle.of(context).textOnDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: MobileUiStyle.of(context).radius.md,
                  ),
                ),
                child: const Text(OrderHelpStrings.viewProgress),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
