import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../../support_orders/models/support_order.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/admin_strings.dart';
import 'admin_surface.dart';

class AdminOrderTable extends StatelessWidget {
  const AdminOrderTable({
    super.key,
    required this.orders,
    required this.onOpen,
  });
  final List<SupportOrder> orders;
  final ValueChanged<SupportOrder> onOpen;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 900 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.3;
        return AdminSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (wide)
                Container(
                  color: isDark ? const Color(0x88040D1E) : null,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      _cell(AdminStrings.orderCode, 2, isDark),
                      _cell(AdminStrings.route, 4, isDark),
                      _cell(AdminStrings.status, 2, isDark),
                      _cell(AdminStrings.amount, 2, isDark),
                      _cell(AdminStrings.created, 2, isDark),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              for (final order in orders) ...[
                Divider(
                  height: 1,
                  color: isDark
                      ? ReviewHudColors.borderSubtle
                      : AppColors.border,
                ),
                Semantics(
                  button: true,
                  label: '${AdminStrings.details} ${order.trackingCode}',
                  child: InkWell(
                    key: ValueKey('admin-order-${order.id}'),
                    onTap: () => onOpen(order),
                    hoverColor: isDark
                        ? ReviewHudColors.cyan.withValues(alpha: 0.06)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: wide
                          ? Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    order.trackingCode,
                                    style: AppTextStyles.mono.copyWith(
                                      color: isDark
                                          ? ReviewHudColors.cyan
                                          : null,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 4,
                                  child: _addresses(order, isDark),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: _status(order, isDark),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    formatVnd(order.totalPrice),
                                    style: AppTextStyles.mono.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? ReviewHudColors.emerald
                                          : null,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    SupportOrderUi.formatDateTime(
                                      order.createdAt,
                                    ),
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: isDark
                                          ? ReviewHudColors.textSecondary
                                          : null,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 48,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: isDark
                                        ? ReviewHudColors.cyan
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: AppSpacing.md,
                                  runSpacing: AppSpacing.sm,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      order.trackingCode,
                                      style: AppTextStyles.mono.copyWith(
                                        color: isDark
                                            ? ReviewHudColors.cyan
                                            : null,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    _status(order, isDark),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                _addresses(order, isDark),
                                const SizedBox(height: AppSpacing.md),
                                Wrap(
                                  spacing: AppSpacing.xl,
                                  runSpacing: AppSpacing.sm,
                                  children: [
                                    Text(
                                      formatVnd(order.totalPrice),
                                      style: AppTextStyles.mono.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? ReviewHudColors.emerald
                                            : null,
                                      ),
                                    ),
                                    Text(
                                      SupportOrderUi.formatDateTime(
                                        order.createdAt,
                                      ),
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: isDark
                                            ? ReviewHudColors.textSecondary
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _cell(String label, int flex, bool isDark) => Expanded(
    flex: flex,
    child: Text(
      label.toUpperCase(),
      style: AppTextStyles.mono.copyWith(
        fontSize: 10.5,
        letterSpacing: 0.7,
        color: isDark ? ReviewHudColors.textMuted : AppColors.textSecondary,
      ),
    ),
  );
  Widget _addresses(SupportOrder order, bool isDark) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        order.pickupAddress,
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark ? ReviewHudColors.text : null,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        '→ ${order.deliveryAddress}',
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark
              ? ReviewHudColors.textSecondary
              : AppColors.textSecondary,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );
  Widget _status(SupportOrder order, bool isDark) {
    final tone = SupportOrderUi.statusColor(order.status);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: isDark ? 0.18 : 0.1),
          borderRadius: AppRadius.sm,
          border: isDark
              ? Border.all(color: tone.withValues(alpha: 0.5))
              : null,
        ),
        child: Text(
          SupportOrderUi.statusLabel(order.status),
          style: AppTextStyles.labelSmall.copyWith(
            color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
            fontWeight: isDark ? FontWeight.w600 : null,
          ),
        ),
      ),
    );
  }
}
