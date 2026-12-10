import 'package:flutter/material.dart';
import '../widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../core/providers/customer_providers.dart';
import '../../../../core/providers/driver_nav_session_provider.dart';
import 'driver_navigation_screen.dart';
import 'widgets/driver_order_cancellation_guard.dart';
import '../home/utils/driver_home_formatters.dart';
import '../home/widgets/driver_order_offer_summary.dart';
import '../../recipient_hold/driver_held_order_card.dart';

void openDriverAcceptedOrder(
  BuildContext context,
  String orderId, {
  required String driverUserId,
}) {
  prepareDriverAcceptedOrderNavigation(
    context,
    orderId,
    driverUserId: driverUserId,
  )();
}

/// Giữ navigation entry trước khi Realtime gỡ thẻ đơn khỏi màn hình.
VoidCallback prepareDriverAcceptedOrderNavigation(
  BuildContext context,
  String orderId, {
  required String driverUserId,
  bool rootNavigator = false,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final navigator = Navigator.of(context, rootNavigator: rootNavigator);
  return () {
    if (!navigator.mounted) return;
    container.invalidate(orderByIdProvider(orderId));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => DriverOrderCancellationGuard(
          orderId: orderId,
          onCancelled: () => container
              .read(driverNavSessionsProvider.notifier)
              .remove(orderId),
          child: DriverAcceptedOrderScreen(
            orderId: orderId,
            driverUserId: driverUserId,
          ),
        ),
      ),
    );
  };
}

/// Đọc lại đơn đã được backend xác nhận trước khi hiển thị hàng và quy trình giao.
class DriverAcceptedOrderScreen extends ConsumerWidget {
  const DriverAcceptedOrderScreen({
    super.key,
    required this.orderId,
    required this.driverUserId,
  });
  final String orderId;
  final String driverUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderByIdProvider(orderId));
    // Riverpod giữ dữ liệu lần đọc trước trong lúc tải lại cùng mã đơn.
    final latest = order.isLoading || order.hasError ? null : order.valueOrNull;
    final accepted = latest?.driverId == driverUserId ? latest : null;
    if (accepted != null && accepted.isRecipientHeld) {
      return Scaffold(
        appBar: AppBar(title: const Text('Đơn đang giữ')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: DriverHeldOrderCard(order: accepted),
        ),
      );
    }
    if (accepted != null && isActiveDriverOrder(accepted)) {
      return DriverNavigationScreen(
        key: ValueKey((
          orderId,
          driverUserId,
          accepted.driverMonitoring?.assignmentId,
        )),
        order: accepted,
      );
    }
    return Scaffold(
      backgroundColor: DriverColors.bgLight,
      appBar: AppBar(
        backgroundColor: DriverColors.bgCard,
        foregroundColor: DriverColors.primary,
        title: Text(
          DriverOrderPresentationStrings.details,
          style: AppTextStyles.headingSmall,
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          child: order.isLoading
              ? const LinearProgressIndicator(
                  color: DriverColors.accent,
                  backgroundColor: DriverColors.accentLight,
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      latest != null && accepted == null
                          ? DriverOrderPresentationStrings.assignmentChanged
                          : DriverOrderPresentationStrings.loadError,
                      style: AppTextStyles.headingSmall,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OutlinedButton(
                      onPressed: () =>
                          ref.invalidate(orderByIdProvider(orderId)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: DriverColors.primary,
                        minimumSize: const Size(48, 48),
                        shape: const RoundedRectangleBorder(
                          borderRadius: DriverRadius.full,
                        ),
                        textStyle: AppTextStyles.labelLarge,
                      ),
                      child: const Text(DriverOrderPresentationStrings.retry),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
