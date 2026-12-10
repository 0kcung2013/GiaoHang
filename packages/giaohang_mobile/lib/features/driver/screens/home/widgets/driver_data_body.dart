import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../utils/driver_home_formatters.dart';
import 'driver_home_banner.dart';
import 'driver_home_layout.dart';
import 'driver_priority_orders.dart';
import 'driver_state_widgets.dart';
import 'driver_weather_support_card.dart';
import '../../../cancellation/driver_cancellation_providers.dart';
import '../../../cancellation/driver_cancellation_strings.dart';
import '../../../cancellation/widgets/driver_acceptance_lock_card.dart';
import '../../../offer_transfer/models/driver_offer_transfer_state.dart';
import '../../../offer_transfer/driver_offer_transfer_strings.dart';

/// Dashboard: thời gian khóa, trạng thái nhận đơn và công việc đã nhận.
class DriverDashboardBody extends ConsumerWidget {
  final String userId;
  final DriverHomeLayout layout;

  const DriverDashboardBody({
    super.key,
    required this.userId,
    required this.layout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverAsync = ref.watch(driverByUserIdProvider(userId));

    return driverAsync.when(
      loading: () => const DriverLoadingState(),
      error: (_, _) => DriverErrorState(
        onRetry: () {
          ref.invalidate(driverByUserIdProvider(userId));
        },
      ),
      data: (driver) {
        if (driver == null) return const MissingDriverProfileState();
        final acceptanceAsync = ref.watch(
          driverAcceptanceStateProvider(userId),
        );
        final acceptance = acceptanceAsync.valueOrNull;
        if (acceptance == null) {
          if (acceptanceAsync.hasError) {
            return DriverErrorState(
              onRetry: () =>
                  ref.invalidate(driverAcceptanceStateProvider(userId)),
            );
          }
          return const DriverLoadingState();
        }
        final acceptanceLocked = acceptance.isLocked;

        final driverOrdersAsync = ref.watch(
          driverOrdersProvider(driver.userId),
        );
        final driverOrdersValue = driverOrdersAsync.valueOrNull;
        if (driverOrdersAsync.isLoading && driverOrdersValue == null) {
          return const DriverLoadingState();
        }
        if (driverOrdersAsync.hasError && driverOrdersValue == null) {
          return DriverErrorState(
            onRetry: () => ref.invalidate(driverOrdersProvider(driver.userId)),
          );
        }

        final driverOrders = driverOrdersValue ?? const <OrderModel>[];
        final activeOrders = driverOrders.where(isActiveDriverOrder).toList();
        final hasActiveOrder = activeOrders.isNotEmpty;
        final tasks = DriverPriorityOrders(activeOrders: activeOrders);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: layout.sectionGap,
          children: [
            if (acceptanceLocked)
              DriverAcceptanceLockCard(
                lockedUntil: acceptance.lockedUntil!,
                now: acceptance.now,
                goodsRecoveryUntil: acceptance.goodsRecoveryUntil,
                operationalLockUntil: acceptance.operationalLockUntil,
                description:
                    acceptance.goodsRecoveryUntil?.isAfter(acceptance.now()) ==
                        true
                    ? 'Xem Điểm vi phạm để đọc quyết định và gửi kháng cáo.'
                    : acceptance.lockReason ==
                          DriverOfferTransferState.lockReason
                    ? DriverOfferTransferStrings.lockDescription
                    : DriverCancellationStrings.lockDescription,
                onExpired: () {
                  ref.invalidate(driverAcceptanceStateProvider(userId));
                  ref.invalidate(availableOrdersProvider(userId));
                },
              ),
            if (hasActiveOrder) tasks,
            if (!acceptanceLocked)
              DriverHomeBanner(isOnline: driver.isAvailable),
            if (!acceptanceLocked && driver.isAvailable)
              DriverWeatherSupportCard(userId: userId),
            if (!hasActiveOrder && !acceptanceLocked) tasks,
          ],
        );
      },
    );
  }
}
