import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../goods_recovery/goods_recovery_entries.dart';
import '../../support/widgets/support_lookup_panel.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_order_repository.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';
import '../widgets/support_order_detail_sections.dart';
import '../widgets/support_order_information.dart';
import '../widgets/support_order_information_components.dart';
import '../widgets/support_order_proofs.dart';
import '../widgets/support_orders_hud.dart';
import '../widgets/support_order_lookup_header.dart';
import '../widgets/support_order_lookup_style.dart';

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
    final onLightSupportSurface =
        Theme.of(context).brightness == Brightness.light &&
        isSupportWorkSurface(context);
    final useDarkHud = darkHud && !onLightSupportSurface;
    final content = SupportOrderDetailContent(
      order: order,
      repository: repository,
      compactLookup: asPanel,
      onClose: () => Navigator.of(context).pop(),
    );
    if (asPanel) {
      return SupportLookupPanel(
        width: 560,
        darkHud: useDarkHud,
        child: content,
      );
    }
    final dialog = Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: useDarkHud
          ? ReviewHudColors.bgBase
          : SupportWorkColors.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: useDarkHud ? AppRadius.xl : SupportWorkRadius.modalBorder,
        side: BorderSide(
          color: useDarkHud
              ? ReviewHudColors.borderStrong
              : SupportWorkColors.border,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980, maxHeight: 760),
        child: content,
      ),
    );
    if (useDarkHud) {
      if (Theme.of(context).brightness != Brightness.dark) {
        return Theme(
          data: reviewHudThemeData(Theme.of(context)),
          child: dialog,
        );
      }
      return dialog;
    }
    if (!onLightSupportSurface) {
      return Theme(
        data: supportWorkThemeData(Theme.of(context)),
        child: dialog,
      );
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

  Color _darkStatusColor(String status) => switch (status) {
    'delivered' => ReviewHudColors.emerald,
    'cancelled' => ReviewHudColors.red,
    'delivering' || 'picking_up' => ReviewHudColors.cyan,
    'assigned' || 'confirmed' => ReviewHudColors.blue,
    _ => ReviewHudColors.amber,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lookup = OrderLookupStyle.of(context);
    final statusColor = isDark
        ? _darkStatusColor(order.status)
        : orderStatusHudColor(order.status);
    return Column(
      children: [
        if (lookup)
          OrderLookupHeader(order: order, onClose: onClose)
        else
          Container(
            color: isDark
                ? ReviewHudColors.surfaceStrong
                : SupportWorkColors.panel,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: isDark ? 0.16 : 0.10),
                    borderRadius: isDark
                        ? AppRadius.md
                        : SupportWorkRadius.controlBorder,
                    border: Border.all(
                      color: statusColor.withValues(
                        alpha: isDark ? 0.45 : 0.30,
                      ),
                    ),
                  ),
                  child: Icon(
                    Icons.inventory_2_rounded,
                    size: 20,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        order.trackingCode,
                        style: isDark
                            ? AppTextStyles.mono.copyWith(
                                color: ReviewHudColors.cyan,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              )
                            : SupportWorkText.mono(
                                color: SupportWorkColors.text,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        SupportOrderUi.statusLabel(order.status),
                        style: isDark
                            ? AppTextStyles.labelSmall.copyWith(
                                color: statusColor,
                              )
                            : SupportWorkText.sans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: onClose,
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : SupportWorkColors.textSecondary,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        Divider(
          height: 1,
          color: isDark ? ReviewHudColors.border : SupportWorkColors.border,
        ),
        Expanded(
          child: ColoredBox(
            color: lookup ? SupportWorkColors.bgPage : Colors.transparent,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(lookup ? 14 : AppSpacing.xl),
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
        ),
      ],
    );
  }
}
