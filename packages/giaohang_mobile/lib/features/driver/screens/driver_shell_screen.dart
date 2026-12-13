import 'dart:async';
import 'widgets/driver_ui_tokens.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:latlong2/latlong.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../core/location/driver_foreground_location_service.dart';
import '../../../core/models/driver_order_cancellation_event.dart';
import '../../../core/models/order_model.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../core/providers/location_providers.dart';
import '../../../core/providers/driver_task_priority_provider.dart';
import '../../notifications/models/notification_inbox_item.dart';
import '../../notifications/widgets/notification_bell_button.dart';
import 'account/driver_account_screen.dart';
import 'account/utils/driver_account_style.dart';
import 'account/widgets/driver_account_header_title.dart';
import 'earnings/driver_earnings_screen.dart';
import 'earnings/utils/driver_finance_strings.dart';
import 'free_pick/driver_free_pick_screen.dart';
import 'home/home_screen.dart';
import 'home/utils/driver_dashboard_location.dart';
import 'home/utils/driver_home_formatters.dart';
import 'home/widgets/driver_incoming_offer_overlay.dart';
import 'home/widgets/driver_incoming_offer_host.dart';
import 'orders/driver_orders_screen.dart';
import 'widgets/driver_drawer.dart';
import 'widgets/driver_active_delivery_location_tracker.dart';
import 'widgets/driver_cold_start_gate.dart';
import 'widgets/driver_online_presence_host.dart';
import 'widgets/driver_gps_debug_dialog.dart';
import '../cancellation/driver_cancellation_providers.dart';
import '../monitoring/driver_monitoring_providers.dart';
import '../../help_center/widgets/help_center_button.dart';
import '../dispatch_preferences/dispatch_preferences_page.dart';
import '../dispatch_preferences/dispatch_preferences_strings.dart';
import '../violations/driver_violation_repository.dart';
import '../violations/driver_violations_screen.dart';

class DriverShellScreen extends ConsumerStatefulWidget {
  const DriverShellScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<DriverShellScreen> createState() => _DriverShellScreenState();
}

class _DriverShellScreenState extends ConsumerState<DriverShellScreen> {
  static const _titles = [
    'Tổng quan',
    'Đơn hàng',
    DriverFinanceStrings.title,
    'Tài khoản',
    'FreePick',
    DispatchPreferencesStrings.title,
    driverViolationsTitle,
  ];

  late int _currentIndex;
  bool _hasOpenedEarnings = false;
  bool _hasOpenedFreePick = false;
  bool _hasOpenedDispatchPreferences = false;
  String? _lastHandledCancellationEventId;
  final Set<String> _handledCancelledOrderIds = {};
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _openTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(covariant DriverShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _openTab(widget.initialTab);
    }
  }

  void _openTab(int index) {
    _currentIndex = index.clamp(0, _titles.length - 1);
    if (_currentIndex == 2) _hasOpenedEarnings = true;
    if (_currentIndex == 4) _hasOpenedFreePick = true;
    if (_currentIndex == 5) _hasOpenedDispatchPreferences = true;
  }

  void _selectTab(int index) {
    if (index != _currentIndex) setState(() => _openTab(index));
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      // Retain one physical position across tabs/maps; release it on logout.
      ref.watch(driverPhysicalPositionProvider.select((_) => null));
      ref.watch(driverArrivalFixProvider.select((_) => null));
      ref.watch(driverPriorityOrderIdProvider.select((_) => null));
    }
    final acceptanceState = currentUser == null
        ? null
        : ref.watch(driverAcceptanceStateProvider(currentUser.id)).valueOrNull;
    final availableOffers = currentUser == null
        ? const <OrderModel>[]
        : ref.watch(availableOrdersProvider(currentUser.id)).valueOrNull ??
              const <OrderModel>[];
    final incomingOffer = selectIncomingOfferForTab(
      tabIndex: _currentIndex,
      offers: acceptanceState != null && !acceptanceState.isLocked
          ? availableOffers
          : const [],
    );
    final incomingOfferPosition = currentUser == null || incomingOffer == null
        ? null
        : _resolveIncomingOfferPosition(currentUser: currentUser);

    if (currentUser != null) {
      ref.watch(driverCancelledOrderRealtimeProvider(currentUser.id));
      ref.listen(driverOrdersProvider(currentUser.id), (previous, next) {
        final nextOrders = next.valueOrNull;
        final hasActiveOrder = nextOrders?.any(isActiveDriverOrder) ?? true;
        if (!hasActiveOrder) {
          unawaited(DriverForegroundLocationService.stop());
        }
        final prevOrders = previous?.valueOrNull;
        if (prevOrders != null && nextOrders != null) {
          _detectSupportCancellation(
            previousOrders: prevOrders,
            nextOrders: nextOrders,
            driverUserId: currentUser.id,
          );
        }
      });
      ref.listen(driverOrderCancellationEventProvider, (previous, next) {
        if (next == null || next.eventId == _lastHandledCancellationEventId) {
          return;
        }
        _lastHandledCancellationEventId = next.eventId;
        _handledCancelledOrderIds.add(next.orderId);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showCancelledDialog(next, currentUser.id);
          }
        });
      });
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Scaffold(
          key: _scaffoldKey,
          backgroundColor: DriverAccountStyle.background,
          appBar: AppBar(
            toolbarHeight: MediaQuery.textScalerOf(context).scale(18) > 23
                ? _currentIndex == 2 ||
                          _currentIndex == 5 ||
                          _currentIndex == driverViolationsTabIndex
                      ? 104
                      : AppSpacing.bottomNavHeight
                : 64,
            leading: IconButton(
              style: IconButton.styleFrom(
                foregroundColor: DriverAccountStyle.accentInk,
                backgroundColor: DriverAccountStyle.avatar.withValues(
                  alpha: .3,
                ),
              ),
              tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            titleSpacing: AppSpacing.xs,
            title: DriverAccountHeaderTitle(title: _titles[_currentIndex]),
            backgroundColor: DriverAccountStyle.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            iconTheme: const IconThemeData(color: DriverColors.primary),
            actions: [
              const HelpCenterButton(),
              if (kDebugMode)
                IconButton(
                  tooltip: 'Kiểm tra vị trí',
                  onPressed: _showGpsDebugSheet,
                  icon: const Icon(Icons.my_location_rounded),
                ),
              const NotificationBellButton(
                audience: NotificationAudience.driver,
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: ColoredBox(
                color: DriverColors.border,
                child: const SizedBox(height: 1),
              ),
            ),
          ),
          drawer: DriverDrawer(
            userId: currentUser?.id,
            currentIndex: _currentIndex,
            onNavigate: _selectTab,
          ),
          body: SafeArea(
            child: currentUser == null
                ? _buildDriverContent(currentUser)
                : DriverColdStartGate(
                    userId: currentUser.id,
                    child: DriverOnlinePresenceHost(
                      userId: currentUser.id,
                      child: _buildDriverContent(currentUser),
                    ),
                  ),
          ),
        ),
        if (currentUser != null)
          DriverIncomingOfferHost(
            order: incomingOffer,
            driverUserId: currentUser.id,
            driverPosition: incomingOfferPosition,
            now: acceptanceState?.now,
          ),
      ],
    );
  }

  Widget _buildDriverContent(User? currentUser) {
    return Stack(
      children: [
        IndexedStack(
          index: _currentIndex,
          children: [
            const DriverHomeScreen(),
            const DriverOrdersScreen(),
            if (_hasOpenedEarnings)
              const DriverEarningsScreen()
            else
              const SizedBox.shrink(),
            const DriverAccountScreen(),
            if (_hasOpenedFreePick)
              const DriverFreePickScreen()
            else
              const SizedBox.shrink(),
            if (_hasOpenedDispatchPreferences && currentUser != null)
              DispatchPreferencesPage(userId: currentUser.id)
            else
              const SizedBox.shrink(),
            if (_currentIndex == driverViolationsTabIndex)
              const DriverViolationsContent()
            else
              const SizedBox.shrink(),
          ],
        ),
        if (currentUser != null)
          DriverActiveDeliveryLocationTracker(userId: currentUser.id),
      ],
    );
  }

  LatLng? _resolveIncomingOfferPosition({required User currentUser}) {
    final driver = ref
        .watch(driverByUserIdProvider(currentUser.id))
        .valueOrNull;
    if (driver == null) return null;

    final currentPosition = ref.watch(currentPositionProvider).valueOrNull;
    final dashboardPosition =
        ref.watch(driverPhysicalPositionProvider) ??
        resolveDriverDashboardPosition(
          locationMode: ref.watch(driverLocationModeProvider),
          email: currentUser.email,
          rawLat: currentPosition?.latitude,
          rawLng: currentPosition?.longitude,
          storedLat: driver.currentLat,
          storedLng: driver.currentLng,
        );
    final offerPosition = resolveDriverOfferPosition(
      dashboardPosition: dashboardPosition,
      storedLat: driver.currentLat,
      storedLng: driver.currentLng,
    );
    return offerPosition;
  }

  void _showGpsDebugSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DriverGpsDebugSheet(),
    );
  }

  void _detectSupportCancellation({
    required List<OrderModel> previousOrders,
    required List<OrderModel> nextOrders,
    required String driverUserId,
  }) {
    final nextById = {for (final order in nextOrders) order.id: order};
    final selfCancelled = ref.read(driverSelfCancelledOrderIdsProvider);
    final monitoringReleases = ref.read(handledDriverMonitoringReleasesProvider);

    for (final prev in previousOrders) {
      if (!isActiveDriverOrder(prev)) continue;
      if (_handledCancelledOrderIds.contains(prev.id) ||
          selfCancelled.contains(prev.id) ||
          monitoringReleases.any((key) => key.startsWith('${prev.id}:'))) {
        continue;
      }
      final curr = nextById[prev.id];
      final cancelledInPlace = curr != null && curr.status == 'cancelled';
      final removedFromDriver = curr == null;
      if (!cancelledInPlace && !removedFromDriver) continue;

      final code = prev.trackingCode;
      _handledCancelledOrderIds.add(prev.id);
      ref.read(driverOrderCancellationEventProvider.notifier).state =
          DriverOrderCancellationEvent(
            eventId:
                'support_cancelled:${prev.id}:${DateTime.now().millisecondsSinceEpoch}',
            orderId: prev.id,
            driverId: driverUserId,
            orderCode: code,
            title: cancelledInPlace
                ? 'CSKH đã huỷ đơn'
                : 'CSKH đã huỷ phân công đơn',
            message: cancelledInPlace
                ? 'Đơn $code đã được CSKH huỷ. '
                      'Bạn có thể tiếp tục nhận đơn khác.'
                : 'Đơn $code đã được CSKH huỷ khỏi tài khoản của bạn. '
                      'Bạn có thể tiếp tục nhận đơn khác.',
          );
      break;
    }
  }

  void _showCancelledDialog(
    DriverOrderCancellationEvent event,
    String currentUserId,
  ) {
    final title = event.title ?? 'Khách hàng đã huỷ đơn';
    final message =
        event.message ??
        'Đơn ${event.orderCode} đã bị huỷ. '
            'Bạn có thể tiếp tục nhận đơn khác.';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(AppSpacing.xl2),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          decoration: BoxDecoration(
            color: DriverColors.bgCard,
            borderRadius: DriverRadius.xl2,
            boxShadow: AppShadow.elevated,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: DriverColors.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cancel_rounded,
                  color: DriverColors.error,
                  size: 30,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.headingMedium.copyWith(
                  color: DriverColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: DriverColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl2),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverColors.accent,
                    foregroundColor: DriverColors.textOnAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: DriverRadius.full,
                    ),
                  ),
                  child: Text(
                    'Đã hiểu',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: DriverColors.textOnAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      ref.invalidate(availableOrdersProvider(currentUserId));
      ref.invalidate(driverOrdersProvider(currentUserId));
    });
  }
}
