import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/models/order_model.dart';
import '../driver_home_strings.dart';
import '../services/driver_offer_sound.dart';
import 'driver_incoming_offer_overlay.dart';

typedef _OfferContent = ({OrderModel order, LatLng? position});

/// Một lời mời trên root Navigator, phía trên mọi tab, drawer và màn hình phụ.
/// Navigator con giữ sheet xác nhận trong vòng đời của chính lời mời đó.
class DriverIncomingOfferHost extends StatefulWidget {
  const DriverIncomingOfferHost({
    super.key,
    required this.order,
    required this.driverUserId,
    required this.now,
    this.driverPosition,
    this.soundFactory,
  });

  final OrderModel? order;
  final String driverUserId;
  final DateTime Function()? now;
  final LatLng? driverPosition;
  final DriverOfferSound Function()? soundFactory;

  @override
  State<DriverIncomingOfferHost> createState() =>
      _DriverIncomingOfferHostState();
}

class _DriverIncomingOfferHostState extends State<DriverIncomingOfferHost>
    with WidgetsBindingObserver {
  late final DriverOfferSound _sound;
  bool _foreground = true;
  PageRoute<void>? _route;
  ValueNotifier<_OfferContent>? _content;
  String? _offerKey;
  String? _resolvedOfferKey;
  String? _lastAlertedOfferKey;
  Timer? _expiry;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _sound = widget.soundFactory?.call() ?? DriverOfferSound();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    unawaited(_sound.warmUp());
    _syncAudioImmediately();
    _scheduleSync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _syncAudioImmediately();
      _scheduleSync();
    } else {
      unawaited(_sound.stop());
    }
  }

  @override
  void didUpdateWidget(covariant DriverIncomingOfferHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAudioImmediately();
    _scheduleSync();
  }

  String? _activeOfferKey() {
    final order = widget.order;
    final now = widget.now;
    if (order == null ||
        now == null ||
        !order.isOfferedToDriverAt(widget.driverUserId, now())) {
      return null;
    }
    final key = '${widget.driverUserId}/${order.id}/${order.offerExpiresAt}';
    if (key == _resolvedOfferKey) return null;
    return key;
  }

  void _syncAudioImmediately() {
    final key = _activeOfferKey();
    if (key == null) {
      if (_offerKey != null) {
        unawaited(_sound.stop());
      }
      return;
    }
    if (_foreground) {
      unawaited(_sound.start());
    }
  }

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _syncOffer();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _syncOffer() {
    _expiry?.cancel();
    final order = widget.order;
    final now = widget.now;
    final key = _activeOfferKey();
    if (order == null || now == null || key == null) {
      _closeOffer();
      return;
    }
    if (_foreground) unawaited(_sound.start());
    if (_offerKey != key) {
      _removeOfferRoute();
      final content = ValueNotifier<_OfferContent>((
        order: order,
        position: widget.driverPosition,
      ));
      final driverUserId = widget.driverUserId;
      final route = PageRouteBuilder<void>(
        settings: const RouteSettings(
          name: DriverHomeStrings.incomingOfferRoute,
        ),
        fullscreenDialog: true,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppDuration.fast,
        reverseTransitionDuration: Duration.zero,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        pageBuilder: (_, _, _) => PopScope(
          canPop: false,
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => ValueListenableBuilder<_OfferContent>(
                valueListenable: content,
                builder: (_, value, _) => DriverIncomingOfferOverlay(
                  key: ValueKey(key),
                  order: value.order,
                  driverUserId: driverUserId,
                  driverPosition: value.position,
                  onResolved: () {
                    // Không gỡ nhầm lời mời kế tiếp nếu HTTP cũ trả về muộn.
                    _resolvedOfferKey = key;
                    if (_offerKey == key) _closeOffer();
                  },
                ),
              ),
            ),
          ),
        ),
      );
      _route = route;
      _offerKey = key;
      _content = content;
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context, rootNavigator: true).push(route);
      // Chờ cả Navigator con (sheet) tháo khỏi tree rồi mới hủy notifier.
      unawaited(route.completed.then((_) => content.dispose()));
      if (_lastAlertedOfferKey != key) {
        _lastAlertedOfferKey = key;
        unawaited(_playArrivalFeedback());
      }
    } else {
      _content!.value = (order: order, position: widget.driverPosition);
    }
    final deadline = order.offerExpiresAt!.isBefore(order.assignmentDeadline)
        ? order.offerExpiresAt!
        : order.assignmentDeadline;
    _expiry = Timer(deadline.difference(now()), _syncOffer);
  }

  void _removeOfferRoute() {
    _expiry?.cancel();
    final route = _route;
    _route = null;
    _content = null;
    _offerKey = null;
    if (route?.isActive == true) route!.navigator?.removeRoute(route);
  }

  void _closeOffer() {
    unawaited(_sound.stop());
    _removeOfferRoute();
  }

  Future<void> _playArrivalFeedback() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // Thiết bị không hỗ trợ rung vẫn hiển thị lời mời.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sound.dispose());
    _expiry?.cancel();
    final route = _route;
    // dispose có thể chạy khi Navigator đang khóa trong một frame điều hướng.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route?.isActive == true && route?.navigator?.mounted == true) {
        route!.navigator!.removeRoute(route);
      }
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
