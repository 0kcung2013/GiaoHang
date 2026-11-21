import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/providers/customer_providers.dart';
import '../../../order_contact/models/order_contact_message.dart';
import '../../../order_contact/order_contact_strings.dart';
import '../../../order_contact/widgets/order_contact_chat_sheet.dart';
import '../../../order_contact/widgets/order_message_alert_listener.dart';
import '../../business/widgets/business_owner_dashboard.dart';
import 'widgets/dashboard_create_delivery_hero.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_hero.dart';
import 'widgets/dashboard_states.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = Supabase.instance.client.auth.currentUser;

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _Layout.fromWidth(constraints.maxWidth);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            layout.padding,
            layout.topPadding,
            layout.padding,
            AppSpacing.xl3,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.maxWidth),
              child: currentUser == null
                  ? const DashboardLoginRequired()
                  : _DashboardBody(user: currentUser, layout: layout),
            ),
          ),
        );
      },
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.user, required this.layout});

  final User user;
  final _Layout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(customerProfileProvider(user.id));
    ref.watch(ordersRealtimeProvider(user.id));
    final ordersAsync = ref.watch(customerOrdersProvider(user.id));
    final orders = ordersAsync.valueOrNull ?? const <OrderModel>[];
    final activeOrders = orders
        .where((order) => _activeStatuses.contains(order.status))
        .toList(growable: false);
    final messageOrders = orders
        .where((order) => _messageStatuses.contains(order.status))
        .map(
          (order) => OrderMessageAlertOrder(
            orderId: order.id,
            trackingCode: order.trackingCode,
            stage: _contactStage(order.status),
          ),
        )
        .toList(growable: false);

    return OrderMessageAlertListener(
      currentUserId: user.id,
      activeOrders: messageOrders,
      onOpenChat: (order) {
        unawaited(
          showOrderContactChatSheet(
            context: context,
            orderId: order.orderId,
            currentUserId: user.id,
            currentRole: OrderContactSenderRole.customer,
            counterpartName: OrderContactStrings.driverName,
            stage: order.stage,
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardHeader(user: user),
          SizedBox(height: layout.sectionGap),
          if (profile.valueOrNull?.customerType == 'business')
            BusinessOwnerDashboard(ownerId: user.id)
          else if (profile.isLoading && !profile.hasValue)
            const DashboardLoading()
          else ...[
            DashboardCreateDeliveryHero(
              isFirstDelivery: ordersAsync.hasValue && orders.isEmpty,
            ),
            SizedBox(height: layout.sectionGap),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppDuration.fast,
              child: switch (ordersAsync) {
                _ when ordersAsync.isLoading && !ordersAsync.hasValue =>
                  const DashboardLoading(),
                _ when ordersAsync.hasError && !ordersAsync.hasValue =>
                  DashboardError(
                    onRetry: () =>
                        ref.invalidate(customerOrdersProvider(user.id)),
                  ),
                _ when activeOrders.isEmpty => const DashboardEmpty(),
                _ => DashboardActiveDeliveryCard(activeOrders: activeOrders),
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _Layout {
  const _Layout({
    required this.padding,
    required this.topPadding,
    required this.sectionGap,
    required this.maxWidth,
  });

  final double padding;
  final double topPadding;
  final double sectionGap;
  final double maxWidth;

  factory _Layout.fromWidth(double width) {
    if (width >= 1024) {
      return const _Layout(
        padding: AppSpacing.xl3,
        topPadding: AppSpacing.xl2,
        sectionGap: AppSpacing.xl2,
        maxWidth: 680,
      );
    }
    if (width >= 600) {
      return const _Layout(
        padding: AppSpacing.xl3,
        topPadding: AppSpacing.xl2,
        sectionGap: AppSpacing.xl2,
        maxWidth: 600,
      );
    }
    return _Layout(
      padding: width < 360 ? AppSpacing.lg : AppSpacing.screenH,
      topPadding: AppSpacing.sm,
      sectionGap: AppSpacing.lg,
      maxWidth: double.infinity,
    );
  }
}

const _activeStatuses = {
  'pending',
  'confirmed',
  'assigned',
  'picking_up',
  'delivering',
};

const _messageStatuses = {'assigned', 'picking_up', 'delivering'};

OrderContactStage _contactStage(String status) => switch (status) {
  'assigned' || 'picking_up' => OrderContactStage.pickup,
  'delivering' => OrderContactStage.delivery,
  _ => OrderContactStage.general,
};
