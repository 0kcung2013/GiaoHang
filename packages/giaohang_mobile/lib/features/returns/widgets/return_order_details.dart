import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/models/order_model.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../utils/return_navigation_strings.dart';

class ReturnOrderDetails extends StatelessWidget {
  const ReturnOrderDetails({
    required this.order,
    required this.mission,
    required this.showPickup,
    required this.onSelectPickup,
    required this.onOpenMap,
    super.key,
  });

  final OrderModel order;
  final OrderReturn mission;
  final bool showPickup;
  final ValueChanged<bool> onSelectPickup;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: style.accentLight,
                borderRadius: style.radius.lg,
              ),
              child: Icon(
                Icons.assignment_return_rounded,
                color: style.accentInk,
                size: 28,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mission.status == OrderReturnStatus.approved
                        ? ReturnNavigationStrings.readyPanelTitle
                        : ReturnNavigationStrings.returningPanelTitle,
                    style: AppTextStyles.headingSmall.copyWith(
                      color: style.textPrimary,
                    ),
                  ),
                  if (mission.driverReturnEarning > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${ReturnNavigationStrings.returnFee}: +${formatVnd(mission.driverReturnEarning)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: style.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: style.bgWarm,
            borderRadius: style.radius.full,
          ),
          child: Row(
            children: [
              _tab(context, true, ReturnNavigationStrings.pickupTab),
              const SizedBox(width: AppSpacing.xs),
              _tab(context, false, ReturnNavigationStrings.deliveryTab),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DetailSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    showPickup
                        ? Icons.keyboard_return_rounded
                        : Icons.location_on_rounded,
                    color: style.accentInk,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      showPickup
                          ? ReturnNavigationStrings.returnPoint
                          : ReturnNavigationStrings.originalDelivery,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: style.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                showPickup ? mission.destinationAddress : order.deliveryAddress,
                style: AppTextStyles.headingSmall.copyWith(
                  color: style.textPrimary,
                  height: 1.35,
                ),
              ),
              if (!showPickup &&
                  order.recipientName?.trim().isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  [
                    order.recipientName!.trim(),
                    if (order.recipientPhone?.trim().isNotEmpty == true)
                      order.recipientPhone!.trim(),
                  ].join(' \u00b7 '),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: style.textSecondary,
                  ),
                ),
              ],
              if (showPickup &&
                  mission.instruction?.trim().isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.md),
                _InformationRow(
                  icon: Icons.campaign_rounded,
                  label: ReturnNavigationStrings.returnInstruction,
                  value: mission.instruction!.trim(),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                key: const Key('return-open-map'),
                onPressed: onOpenMap,
                style: FilledButton.styleFrom(
                  backgroundColor: style.accent,
                  foregroundColor: style.textOnAccent,
                  minimumSize: const Size(48, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: style.radius.full,
                  ),
                  textStyle: AppTextStyles.labelLarge,
                ),
                icon: const Icon(Icons.navigation_rounded, size: 20),
                label: const Text(ReturnNavigationStrings.openMap),
              ),
            ],
          ),
        ),
        if (order.itemName?.trim().isNotEmpty == true ||
            order.note?.trim().isNotEmpty == true) ...[
          const SizedBox(height: AppSpacing.md),
          _DetailSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (order.itemName?.trim().isNotEmpty == true)
                  _InformationRow(
                    icon: Icons.inventory_2_rounded,
                    label: ReturnNavigationStrings.goods,
                    value: [
                      order.itemName!.trim(),
                      if (order.itemDescription?.trim().isNotEmpty == true)
                        order.itemDescription!.trim(),
                    ].join('\n'),
                  ),
                if (order.itemName?.trim().isNotEmpty == true &&
                    order.note?.trim().isNotEmpty == true)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Divider(height: 1, color: style.border),
                  ),
                if (order.note?.trim().isNotEmpty == true)
                  _InformationRow(
                    icon: Icons.sticky_note_2_rounded,
                    label: ReturnNavigationStrings.note,
                    value: order.note!.trim(),
                  ),
              ],
            ),
          ),
        ],
        if (!showPickup) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            ReturnNavigationStrings.deliveryLocked,
            style: AppTextStyles.bodySmall.copyWith(color: style.textSecondary),
          ),
        ],
      ],
    );
  }

  Widget _tab(BuildContext context, bool pickup, String label) {
    final style = MobileUiStyle.of(context);
    final selected = showPickup == pickup;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: TextButton(
          key: Key(pickup ? 'return-pickup-tab' : 'return-delivery-tab'),
          onPressed: () => onSelectPickup(pickup),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: selected ? style.primary : Colors.transparent,
            foregroundColor: selected ? style.textOnDark : style.textSecondary,
            textStyle: AppTextStyles.labelLarge,
            shape: RoundedRectangleBorder(borderRadius: style.radius.full),
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class _DetailSurface extends StatelessWidget {
  const _DetailSurface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: style.bgCard,
        borderRadius: style.radius.xl,
        border: Border.all(color: style.border),
      ),
      child: child,
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: style.textSecondary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: style.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: style.textPrimary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
