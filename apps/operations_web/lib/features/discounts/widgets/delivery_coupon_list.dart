import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_orders/utils/support_order_ui.dart';
import '../data/delivery_coupon_repository.dart';
import '../delivery_coupon_strings.dart';

enum DeliveryCouponAction { edit, toggle, delete }

class DeliveryCouponList extends StatelessWidget {
  const DeliveryCouponList({
    super.key,
    required this.coupons,
    required this.onAction,
    required this.busy,
  });

  final List<DeliveryCoupon> coupons;
  final void Function(DeliveryCoupon, DeliveryCouponAction) onAction;
  final bool busy;

  static const _detailLabels = [
    DeliveryCouponStrings.amount,
    DeliveryCouponStrings.usage,
    DeliveryCouponStrings.spent,
    DeliveryCouponStrings.expiry,
    DeliveryCouponStrings.status,
  ];

  String _status(DeliveryCoupon coupon, DateTime now) {
    if (!coupon.enabled) return DeliveryCouponStrings.paused;
    if (now.isBefore(coupon.starts)) return DeliveryCouponStrings.scheduled;
    if (!now.isBefore(coupon.ends)) return DeliveryCouponStrings.expired;
    if (coupon.used >= coupon.total) return DeliveryCouponStrings.exhausted;
    if (coupon.used + coupon.reserved >= coupon.total) {
      return DeliveryCouponStrings.heldOut;
    }
    return DeliveryCouponStrings.active;
  }

  List<String> _details(DeliveryCoupon coupon, DateTime now) => [
    coupon.type == 'fixed'
        ? formatVnd(coupon.value)
        : '${coupon.value}% · ${DeliveryCouponStrings.cap} ${formatVnd(coupon.maximum!)}',
    '${coupon.used} / ${coupon.total}',
    formatVnd(coupon.spent),
    SupportOrderUi.formatDateTime(coupon.ends),
    _status(coupon, now),
  ];

  Widget _actions(BuildContext context, DeliveryCoupon coupon) {
    final editable = !coupon.hasUsageHistory;
    return PopupMenuButton<DeliveryCouponAction>(
      tooltip: DeliveryCouponStrings.actions,
      enabled: !busy,
      onSelected: (action) => onAction(coupon, action),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: DeliveryCouponAction.edit,
          enabled: editable,
          child: const Text(DeliveryCouponStrings.edit),
        ),
        PopupMenuItem(
          value: DeliveryCouponAction.toggle,
          child: Text(
            coupon.enabled
                ? DeliveryCouponStrings.paused
                : DeliveryCouponStrings.resume,
          ),
        ),
        PopupMenuItem(
          value: DeliveryCouponAction.delete,
          enabled: editable,
          child: Text(
            DeliveryCouponStrings.delete,
            style: editable
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
        ),
        if (!editable)
          const PopupMenuItem(
            enabled: false,
            child: Text(DeliveryCouponStrings.usedCoupon),
          ),
      ],
    );
  }

  Widget _cell(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.md,
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleSmall;
    final now = DateTime.now();
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900 * textScale) {
          return Column(
            spacing: AppSpacing.sm,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final coupon in coupons)
                _compactRow(context, coupon, _details(coupon, now)),
            ],
          );
        }
        return Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder(
            horizontalInside: BorderSide(color: theme.dividerColor),
          ),
          columnWidths: const {
            0: FlexColumnWidth(1.25),
            1: FlexColumnWidth(1.15),
            2: FlexColumnWidth(),
            3: FlexColumnWidth(),
            4: FlexColumnWidth(1.1),
            5: FlexColumnWidth(),
            6: FixedColumnWidth(48),
          },
          children: [
            TableRow(
              children: [
                for (final label in [
                  DeliveryCouponStrings.code,
                  ..._detailLabels,
                ])
                  _cell(
                    Semantics(
                      header: true,
                      child: Text(label, style: titleStyle),
                    ),
                  ),
                const SizedBox.shrink(),
              ],
            ),
            for (final coupon in coupons)
              TableRow(
                children: [
                  _cell(SelectableText(coupon.code, style: titleStyle)),
                  for (final value in _details(coupon, now)) _cell(Text(value)),
                  _actions(context, coupon),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _compactRow(
    BuildContext context,
    DeliveryCoupon coupon,
    List<String> details,
  ) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    coupon.code,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                _actions(context, coupon),
              ],
            ),
            for (var index = 0; index < details.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(
                      child: Text(
                        _detailLabels[index],
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: Text(details[index], textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
