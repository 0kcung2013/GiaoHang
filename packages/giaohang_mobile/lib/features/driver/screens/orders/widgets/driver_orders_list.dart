import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../home/widgets/driver_order_card.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_order_filter.dart';
import '../utils/driver_orders_strings.dart';
import 'driver_completed_order_card.dart';

class DriverOrdersList extends StatelessWidget {
  final DriverOrderFilter filter;
  final List<OrderModel> orders;
  final String? acceptDriverId;
  final Widget? header;
  final EdgeInsets contentPadding;
  final double maxContentWidth;

  const DriverOrdersList({
    super.key,
    required this.filter,
    required this.orders,
    this.acceptDriverId,
    this.header,
    this.contentPadding = EdgeInsets.zero,
    this.maxContentWidth = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: PageStorageKey('driver-orders-${filter.name}'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (header != null)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              contentPadding.left,
              contentPadding.top,
              contentPadding.right,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: _constrain(RepaintBoundary(child: header!)),
            ),
          ),
        if (filter == DriverOrderFilter.completed)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              contentPadding.left,
              header == null ? contentPadding.top : AppSpacing.md,
              contentPadding.right,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: _constrain(const _CompletedRetentionNotice()),
            ),
          ),
        if (orders.isEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              contentPadding.left,
              header == null && filter != DriverOrderFilter.completed
                  ? contentPadding.top
                  : AppSpacing.md,
              contentPadding.right,
              contentPadding.bottom,
            ),
            sliver: SliverToBoxAdapter(
              child: _constrain(_EmptyOrdersState(filter: filter)),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              contentPadding.left,
              header == null && filter != DriverOrderFilter.completed
                  ? contentPadding.top
                  : AppSpacing.md,
              contentPadding.right,
              contentPadding.bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _constrain(
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: filter == DriverOrderFilter.completed
                        ? DriverCompletedOrderCard(order: orders[index])
                        : DriverOrderCard(
                            order: orders[index],
                            acceptDriverId: acceptDriverId,
                            showCancelAction: true,
                            showOrdersSummary: true,
                          ),
                  ),
                ),
                childCount: orders.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _constrain(Widget child) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }
}

class _CompletedRetentionNotice extends StatelessWidget {
  const _CompletedRetentionNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: DriverStitchStyle.tintLow,
        borderRadius: DriverRadius.xl,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.history_rounded,
            color: DriverStitchStyle.secondary,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              DriverOrdersStrings.completedHistoryRetention,
              style: DriverStitchStyle.small,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersState extends StatelessWidget {
  final DriverOrderFilter filter;

  const _EmptyOrdersState({required this.filter});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl2,
        vertical: AppSpacing.xl3,
      ),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverStitchStyle.cardRadius,
        boxShadow: AppShadow.subtle,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: DriverStitchStyle.tintLow,
              borderRadius: DriverRadius.xl,
            ),
            child: Icon(
              filter.icon,
              color: DriverStitchStyle.accentInk,
              size: 28,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            filter.emptyTitle,
            textAlign: TextAlign.center,
            style: DriverStitchStyle.heading,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            filter.emptyMessage,
            textAlign: TextAlign.center,
            style: DriverStitchStyle.body,
          ),
        ],
      ),
    );
  }
}
