import '../navigation/driver_accepted_order_screen.dart';
import '../widgets/driver_ui_tokens.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/location/driver_workload_policy.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show BusinessSettings, DriverModel;
import '../../../../core/providers/business_settings_providers.dart';

import '../../../../core/location/driver_location_producer_policy.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/providers/customer_providers.dart';
import '../../../../core/providers/driver_wallet_providers.dart';
import '../../../../core/providers/location_providers.dart';
import '../../../../core/services/free_pick_service.dart';
import '../home/driver_home_strings.dart';
import '../home/utils/driver_availability_actions.dart';
import '../home/utils/driver_dashboard_location.dart';
import '../home/widgets/driver_state_widgets.dart';
import 'free_pick_providers.dart';
import 'free_pick_strings.dart';
import 'utils/free_pick_radius.dart';
import 'utils/free_pick_wallet_refresh.dart';
import 'widgets/free_pick_map_canvas.dart';
import 'widgets/free_pick_offline_online_bar.dart';
import 'widgets/free_pick_order_carousel.dart';
import 'widgets/free_pick_status_overlay.dart';
import '../../cancellation/driver_cancellation_providers.dart';
import '../../cancellation/driver_cancellation_strings.dart';

class DriverFreePickScreen extends ConsumerStatefulWidget {
  const DriverFreePickScreen({super.key});

  @override
  ConsumerState<DriverFreePickScreen> createState() =>
      _DriverFreePickScreenState();
}

class _DriverFreePickScreenState extends ConsumerState<DriverFreePickScreen> {
  final _mapController = MapController();
  Timer? _searchDebounce;
  Timer? _routeRefresh;
  List<OrderModel> _viewportOrders = const [];
  List<OrderModel> _orders = const [];
  OrderModel? _selectedOrder;
  FreePickViewport? _lastViewport;
  LatLng? _driverPosition;
  DriverLocationMode? _locationMode;
  bool _isEnabled = false;
  bool _isLoading = false;
  bool _isClaiming = false;
  bool _isGoingOnline = false;
  bool _didCenterOnce = false;
  double _radiusMeters = freePickDefaultRadiusMeters;
  double _minimumRadiusMeters = freePickDefaultRadiusMeters;
  double _maximumRadiusMeters = freePickMaximumRadiusMeters;
  int _requestSerial = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _routeRefresh = Timer.periodic(const Duration(seconds: 25), (_) {
      final viewport = _lastViewport;
      if (_isEnabled &&
          !_isLoading &&
          !_isClaiming &&
          _radiusMeters > _minimumRadiusMeters &&
          viewport != null) {
        unawaited(_loadViewport(viewport));
      }
    });
  }

  void _applySearchPolicy(BusinessSettings policy) {
    if (!mounted) return;
    setState(() {
      // Include the legacy range while older orders retain their snapshot.
      _minimumRadiusMeters = math.min(
        freePickDefaultRadiusMeters,
        policy.autoRadiusMeters.toDouble(),
      );
      _maximumRadiusMeters = math.max(
        freePickMaximumRadiusMeters,
        policy.freePickRadiusMeters.toDouble(),
      );
      for (final order in _viewportOrders) {
        _maximumRadiusMeters = math.max(
          _maximumRadiusMeters,
          order.businessPolicy?.freePickRadiusMeters.toDouble() ??
              freePickMaximumRadiusMeters,
        );
      }
      _radiusMeters = _radiusMeters.clamp(
        _minimumRadiusMeters,
        _maximumRadiusMeters,
      );
    });
    final viewport = _lastViewport;
    if (_isEnabled && !_isClaiming && viewport != null) {
      unawaited(_loadViewport(viewport));
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _routeRefresh?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(businessSettingsProvider, (previous, next) {
      final policy = next.asData?.value;
      if (policy != null &&
          policy.revision != previous?.valueOrNull?.revision) {
        _applySearchPolicy(policy);
      }
    });
    ref.listen(driverWalletChangesProvider, (previous, next) {
      reloadFreePickAfterWalletChange(
        previousRevision: previous?.valueOrNull,
        nextRevision: next.valueOrNull,
        isEnabled: _isEnabled,
        viewport: _lastViewport,
        reload: (viewport) => unawaited(_loadViewport(viewport)),
      );
    });

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return const DriverMessageState(
        icon: Icons.lock_outline_rounded,
        title: 'Cần đăng nhập',
        message: 'Đăng nhập bằng tài khoản tài xế để sử dụng FreePick.',
      );
    }

    final driverAsync = ref.watch(driverByUserIdProvider(user.id));
    final acceptanceAsync = ref.watch(driverAcceptanceStateProvider(user.id));
    final acceptance = acceptanceAsync.valueOrNull;
    return driverAsync.when(
      loading: () => const DriverLoadingState(),
      error: (_, _) => DriverErrorState(
        onRetry: () => ref.invalidate(driverByUserIdProvider(user.id)),
      ),
      data: (driver) {
        if (driver == null) return const MissingDriverProfileState();
        final ordersAsync = ref.watch(driverOrdersProvider(driver.userId));
        final offersAsync = ref.watch(availableOrdersProvider(driver.userId));
        final currentPosition = ref.watch(currentPositionProvider).valueOrNull;
        final locationMode = ref.watch(driverLocationModeProvider);
        final position = resolveDriverDashboardPosition(
          locationMode: locationMode,
          email: user.email,
          rawLat: currentPosition?.latitude,
          rawLng: currentPosition?.longitude,
          storedLat: driver.currentLat,
          storedLng: driver.currentLng,
        );
        final hasActiveOrder =
            ordersAsync.valueOrNull?.any(DriverWorkloadPolicy.isWorking) ??
            false;
        final hasActiveOffer = offersAsync.valueOrNull?.isNotEmpty ?? false;
        final enabled =
            driver.isAvailable &&
            !hasActiveOrder &&
            !hasActiveOffer &&
            acceptance != null &&
            !acceptance.isLocked;
        final disabledMessage = !driver.isAvailable
            ? FreePickStrings.offlineStatus
            : (hasActiveOrder || hasActiveOffer)
            ? FreePickStrings.busyStatus
            : acceptanceAsync.hasError
            ? DriverHomeStrings.coldStartErrorTitle
            : acceptance == null
            ? DriverHomeStrings.acceptanceChecking
            : FreePickStrings.disabledDefault;
        _syncRuntimeState(
          position: position,
          locationMode: locationMode,
          enabled: enabled,
        );

        return Stack(
          children: [
            FreePickMapCanvas(
              mapController: _mapController,
              driverPosition: position,
              orders: enabled ? _orders : const [],
              searchRadiusMeters: _radiusMeters,
              minimumRadiusMeters: _minimumRadiusMeters,
              maximumRadiusMeters: _maximumRadiusMeters,
              showSearchRadius: enabled,
              selectedOrderId: _selectedOrder?.id,
              onMapSettled: _onMapSettled,
              onOrderSelected: _selectOrder,
              onLocate: _locateDriver,
              onRadiusIncrease: _increaseRadius,
              onRadiusDecrease: _decreaseRadius,
            ),
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Align(
                alignment: Alignment.topCenter,
                child: FreePickStatusOverlay(
                  minimumRadiusMeters: _minimumRadiusMeters,
                  count: enabled ? _orders.length : 0,
                  isLoading: _isLoading,
                  isEnabled: enabled,
                  radiusMeters: _radiusMeters,
                  disabledMessage: disabledMessage,
                  error: acceptance?.isLocked == true
                      ? DriverCancellationStrings.lockError
                      : _error,
                ),
              ),
            ),
            if (!driver.isAvailable)
              Align(
                alignment: Alignment.bottomCenter,
                child: FreePickOfflineOnlineBar(
                  canGoOnline: acceptance != null && !acceptance.isLocked,
                  isGoingOnline: _isGoingOnline,
                  disabledReason: acceptance?.isLocked == true
                      ? DriverCancellationStrings.lockTitle
                      : null,
                  isCheckingStatus:
                      acceptance == null && !acceptanceAsync.hasError,
                  hasStatusError:
                      acceptance == null && acceptanceAsync.hasError,
                  onRetryStatus: () =>
                      ref.invalidate(driverAcceptanceStateProvider(user.id)),
                  onGoOnline: () => unawaited(_goOnline(driver)),
                ),
              ),
            if (_orders.isNotEmpty && _selectedOrder != null && enabled)
              Align(
                alignment: Alignment.bottomCenter,
                child: FreePickOrderCarousel(
                  orders: _orders,
                  selectedOrderId: _selectedOrder!.id,
                  isClaiming: _isClaiming,
                  onSelected: _selectOrder,
                  onClaim: _claimOrder,
                  driverLat: position?.latitude,
                  driverLng: position?.longitude,
                ),
              ),
          ],
        );
      },
    );
  }

  void _syncRuntimeState({
    required LatLng? position,
    required DriverLocationMode locationMode,
    required bool enabled,
  }) {
    final modeChanged = _locationMode != null && _locationMode != locationMode;
    final becameEnabled = !_isEnabled && enabled;
    final becameDisabled = _isEnabled && !enabled;
    _locationMode = locationMode;
    if (modeChanged || becameDisabled) {
      // Kết quả và request ở vùng GPS cũ hoặc phiên trước không được giữ lại.
      _searchDebounce?.cancel();
      ++_requestSerial;
      _viewportOrders = const [];
      _orders = const [];
      _selectedOrder = null;
      if (modeChanged) _lastViewport = null;
      _isLoading = false;
      _error = null;
      if (modeChanged) _didCenterOnce = false;
    }
    _driverPosition = position;
    _isEnabled = enabled;
    if (position != null && !_didCenterOnce) {
      _didCenterOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          if (modeChanged && _isEnabled) {
            _fitSearchRadius();
          } else {
            _mapController.move(position, FreePickMapCanvas.overviewZoom);
          }
        }
      });
    } else if (becameEnabled && position != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_isEnabled) return;
        _fitSearchRadius();
        try {
          final bounds = _mapController.camera.visibleBounds;
          _onMapSettled(
            FreePickViewport(
              south: bounds.south,
              west: bounds.west,
              north: bounds.north,
              east: bounds.east,
            ),
          );
        } catch (_) {
          final viewport = _lastViewport;
          if (viewport != null) _onMapSettled(viewport);
        }
      });
    }
  }

  void _onMapSettled(FreePickViewport viewport) {
    _lastViewport = viewport;
    _searchDebounce?.cancel();
    if (!_isEnabled ||
        _driverPosition == null ||
        _radiusMeters <= _minimumRadiusMeters) {
      return;
    }
    _searchDebounce = Timer(
      const Duration(milliseconds: 550),
      () => _loadViewport(viewport),
    );
  }

  Future<void> _loadViewport(FreePickViewport viewport) async {
    final position = _driverPosition;
    if (position == null) return;
    final serial = ++_requestSerial;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final orders = await ref
          .read(freePickServiceProvider)
          .getOrdersInViewport(viewport);
      if (!mounted || serial != _requestSerial) return;
      final freePickOrders = ordersSearchableInFreePick(
        orders,
        driverLat: position.latitude,
        driverLng: position.longitude,
        radiusMeters: _radiusMeters,
      );
      setState(() {
        _viewportOrders = orders;
        for (final order in orders) {
          _maximumRadiusMeters = math.max(
            _maximumRadiusMeters,
            (order.businessPolicy?.freePickRadiusMeters ?? 3000).toDouble(),
          );
        }
        _orders = freePickOrders;
        final selectedId = _selectedOrder?.id;
        _selectedOrder = freePickOrders.isEmpty
            ? null
            : freePickOrders.firstWhere(
                (order) => order.id == selectedId,
                orElse: () => freePickOrders.first,
              );
      });
    } catch (error) {
      if (!mounted || serial != _requestSerial) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted && serial == _requestSerial) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _locateDriver() async {
    final raw = await ref.refresh(currentPositionProvider.future);
    if (!mounted) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final driver = ref.read(driverByUserIdProvider(user.id)).valueOrNull;
    final position = resolveDriverDashboardPosition(
      locationMode: ref.read(driverLocationModeProvider),
      email: user.email,
      rawLat: raw?.latitude,
      rawLng: raw?.longitude,
      storedLat: driver?.currentLat,
      storedLng: driver?.currentLng,
    );
    if (position == null) {
      _showMessage('Chưa xác định được vị trí tài xế.', isError: true);
      return;
    }
    _driverPosition = position;
    if (_isEnabled) {
      _fitSearchRadius();
    } else {
      _mapController.move(position, FreePickMapCanvas.overviewZoom);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bounds = _mapController.camera.visibleBounds;
      _onMapSettled(
        FreePickViewport(
          south: bounds.south,
          west: bounds.west,
          north: bounds.north,
          east: bounds.east,
        ),
      );
    });
  }

  void _increaseRadius() {
    _setRadius(
      increaseFreePickRadius(
        _radiusMeters,
        minimum: _minimumRadiusMeters,
        maximum: _maximumRadiusMeters,
      ),
    );
  }

  void _decreaseRadius() {
    _setRadius(
      decreaseFreePickRadius(
        _radiusMeters,
        minimum: _minimumRadiusMeters,
        maximum: _maximumRadiusMeters,
      ),
    );
  }

  void _setRadius(double nextRadius) {
    if (!_isEnabled || nextRadius == _radiusMeters) return;
    final position = _driverPosition;
    final filtered = position == null
        ? const <OrderModel>[]
        : ordersSearchableInFreePick(
            _viewportOrders,
            driverLat: position.latitude,
            driverLng: position.longitude,
            radiusMeters: nextRadius,
          );
    final selectedId = _selectedOrder?.id;
    setState(() {
      _radiusMeters = nextRadius;
      _orders = filtered;
      _selectedOrder = filtered.isEmpty
          ? null
          : filtered.firstWhere(
              (order) => order.id == selectedId,
              orElse: () => filtered.first,
            );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fitSearchRadius();
      final bounds = _mapController.camera.visibleBounds;
      _onMapSettled(
        FreePickViewport(
          south: bounds.south,
          west: bounds.west,
          north: bounds.north,
          east: bounds.east,
        ),
      );
    });
  }

  void _fitSearchRadius() {
    final position = _driverPosition;
    if (position == null) return;
    const distance = Distance();
    final boundary = <LatLng>[
      distance.offset(position, _radiusMeters, 0),
      distance.offset(position, _radiusMeters, 90),
      distance.offset(position, _radiusMeters, 180),
      distance.offset(position, _radiusMeters, 270),
    ];
    try {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: boundary,
          padding: const EdgeInsets.fromLTRB(76, 120, 76, 108),
          maxZoom: FreePickMapCanvas.overviewZoom,
        ),
      );
    } catch (_) {
      _mapController.move(position, FreePickMapCanvas.overviewZoom);
    }
  }

  void _selectOrder(OrderModel order) {
    if (_selectedOrder?.id != order.id) {
      setState(() => _selectedOrder = order);
    }
  }

  Future<void> _goOnline(DriverModel driver) async {
    if (_isGoingOnline) return;
    setState(() => _isGoingOnline = true);
    try {
      await activateDriverOnline(
        context: context,
        ref: ref,
        driver: driver,
        isMounted: () => mounted,
        onOnlineCommitted: () {
          if (mounted) setState(() => _isGoingOnline = false);
        },
      );
    } catch (error) {
      if (mounted) showDriverAvailabilityError(context, error);
    } finally {
      if (mounted && _isGoingOnline) {
        setState(() => _isGoingOnline = false);
      }
    }
  }

  Future<void> _claimOrder(OrderModel order) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || _isClaiming) return;
    final selectedIndex = _orders.indexWhere((item) => item.id == order.id);
    setState(() => _selectedOrder = order);
    setState(() => _isClaiming = true);
    try {
      await ref.read(freePickServiceProvider).claimOrder(order.id);
      if (mounted) {
        openDriverAcceptedOrder(context, order.id, driverUserId: userId);
      }
      ref.invalidate(driverOrdersProvider(userId));
      ref.invalidate(availableOrdersProvider(userId));
      if (!mounted) return;
      setState(() {
        _viewportOrders = _viewportOrders
            .where((item) => item.id != order.id)
            .toList(growable: false);
        final remaining = _orders.where((item) => item.id != order.id).toList();
        _orders = remaining;
        _selectedOrder = remaining.isEmpty
            ? null
            : remaining[selectedIndex.clamp(0, remaining.length - 1)];
      });
      final viewport = _lastViewport;
      if (viewport != null) unawaited(_loadViewport(viewport));
    } catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message.replaceAll('Exception: ', '')),
        backgroundColor: isError ? DriverColors.error : DriverColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
