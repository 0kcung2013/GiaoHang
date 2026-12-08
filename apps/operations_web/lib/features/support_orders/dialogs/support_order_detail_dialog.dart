import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../goods_recovery/goods_recovery_entries.dart';

import '../../support/widgets/support_lookup_panel.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_order_repository.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';
import '../widgets/support_order_detail_sections.dart';
import '../widgets/support_order_information.dart';
import '../widgets/support_order_information_components.dart';
import '../widgets/support_order_proofs.dart';
import '../widgets/support_orders_hud.dart';

Future<void> showSupportOrderDetailDialog(
  BuildContext context, {
  required SupportOrder order,
  required SupportOrderRepository repository,
  bool asPanel = false,
  bool darkHud = false,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: asPanel ? SupportLookupPanel.barrierColor : null,
    builder: (_) => SupportOrderDetailDialog(
      order: order,
      repository: repository,
      asPanel: asPanel,
      darkHud: darkHud,
    ),
  );
}

class SupportOrderDetailDialog extends StatelessWidget {
  const SupportOrderDetailDialog({
    required this.order,
    required this.repository,
    this.asPanel = false,
    this.darkHud = false,
    super.key,
  });

  final SupportOrder order;
  final SupportOrderRepository repository;
  final bool asPanel;
  final bool darkHud;

  @override
  Widget build(BuildContext context) {
    final isDark = darkHud || Theme.of(context).brightness == Brightness.dark;
    final content = SupportOrderDetailContent(
      order: order,
      repository: repository,
      compactLookup: asPanel,
      onClose: () => Navigator.of(context).pop(),
    );
    if (asPanel) {
      return SupportLookupPanel(width: 560, darkHud: isDark, child: content);
    }
    final dialog = Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: isDark ? ReviewHudColors.bgBase : AppColors.bgCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.xl,
        side: isDark
            ? const BorderSide(color: ReviewHudColors.borderStrong)
            : BorderSide.none,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980, maxHeight: 760),
        child: content,
      ),
    );
    if (isDark && Theme.of(context).brightness != Brightness.dark) {
      return Theme(data: reviewHudThemeData(Theme.of(context)), child: dialog);
    }
    return dialog;
  }
}

/// Nội dung chi tiết đơn hàng dùng chung giữa panel nhúng (desktop) và dialog/drawer.
class SupportOrderDetailContent extends StatelessWidget {
  const SupportOrderDetailContent({
    required this.order,
    required this.repository,
    required this.onClose,
    this.compactLookup = false,
    super.key,
  });

  final SupportOrder order;
  final SupportOrderRepository repository;
  final VoidCallback onClose;
  final bool compactLookup;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = isDark
        ? orderStatusHudColor(order.status)
        : SupportOrderUi.statusColor(order.status);
    return Column(
      children: [
        Container(
          color: isDark ? ReviewHudColors.surfaceStrong : null,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDark
                      ? statusColor.withValues(alpha: 0.16)
                      : AppColors.accentLight,
                  borderRadius: AppRadius.md,
                  border: isDark
                      ? Border.all(color: statusColor.withValues(alpha: 0.45))
                      : null,
                ),
                child: Icon(
                  Icons.inventory_2_rounded,
                  color: isDark ? statusColor : AppColors.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      order.trackingCode,
                      style: AppTextStyles.mono.copyWith(
                        color: isDark
                            ? ReviewHudColors.cyan
                            : AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      SupportOrderUi.statusLabel(order.status),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Đóng',
                onPressed: onClose,
                color: isDark ? ReviewHudColors.textSecondary : null,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Divider(
          height: 1,
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SupportOrderInformation(
                  order: order.information,
                  showIdentity: false,
                  compactLookup: compactLookup,
                ),
                if (repository is SupabaseSupportOrderRepository) ...[
                  const SizedBox(height: AppSpacing.lg),
                  GoodsRecoveryEntry(
                    key: ValueKey(order.id),
                    orderId: order.id,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SupportOrderProofs(orderId: order.id, repository: repository),
                const SizedBox(height: AppSpacing.lg),
                SupportOrderInfoSection(
                  icon: Icons.history_rounded,
                  title: 'Lịch sử trạng thái',
                  child: SupportOrderTimelineHistory(
                    orderId: order.id,
                    repository: repository,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
