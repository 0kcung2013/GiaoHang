import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../assistant_strings.dart';
import '../models/assistant_models.dart';

/// Bottom sheet cho phép chọn đơn đang xử lý cần hỗ trợ.
Future<AssistantSupportOrder?> showAssistantOrderPicker(
  BuildContext context,
  List<AssistantSupportOrder> orders,
) {
  return showModalBottomSheet<AssistantSupportOrder>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final style = MobileUiStyle.of(sheetContext);
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
          ),
          child: ListView(
            key: const Key('assistant-order-picker'),
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenH,
              0,
              AppSpacing.screenH,
              AppSpacing.lg,
            ),
            children: [
              Text(
                AssistantStrings.orderSupportPick,
                style: AppTextStyles.headingSmall.copyWith(
                  color: style.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final order in orders)
                Card(
                  elevation: 0,
                  color: style.bgCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: style.radius.lg,
                    side: BorderSide(color: style.border),
                  ),
                  child: ListTile(
                    key: Key('assistant-order-${order.trackingCode}'),
                    onTap: () => Navigator.of(sheetContext).pop(order),
                    title: Text(
                      'Đơn ${order.trackingCode} · ${order.statusLabel}',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: style.primary,
                      ),
                    ),
                    subtitle: Text(
                      '${order.pickupAddress}\n→ ${order.deliveryAddress}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: style.textSecondary,
                      ),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
