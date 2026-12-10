import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/models/notification_model.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'driver_goods_recovery_notice_sheet.dart';
import 'driver_violation_repository.dart';

class DriverGoodsRecoveryNotices {
  DriverGoodsRecoveryNotices({
    required this.navigatorKey,
    required this.loadUnread,
    required this.loadCase,
    required this.acknowledge,
    required this.openCase,
  });

  final GlobalKey<NavigatorState>? navigatorKey;
  final Future<List<NotificationModel>> Function(String userId) loadUnread;
  final Future<ViolationRow?> Function(String recoveryId) loadCase;
  final Future<void> Function(List<String> ids, String userId) acknowledge;
  final ValueChanged<String> openCase;

  static bool isVisible(AppLifecycleState? state) =>
      state == null ||
      state == AppLifecycleState.resumed ||
      (kIsWeb && state == AppLifecycleState.inactive);

  final _pending = <String, NotificationModel>{};
  final _handled = <String>{};
  ModalBottomSheetRoute<DriverRecoveryNoticeAction>? _route;
  String? _userId;
  int _session = 0;
  int? _loadingSession;
  bool _refreshAgain = false;
  bool _scheduled = false;

  void setUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _session++;
    _refreshAgain = false;
    _pending.clear();
    _handled.clear();
    final route = _route;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = route.navigator;
        if (navigator != null && navigator.mounted && route.isActive) {
          navigator.removeRoute(route);
        }
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    if (userId != null) unawaited(refresh());
  }

  Future<void> refresh() async {
    _schedule();
    final user = _userId;
    final session = _session;
    if (user == null) return;
    if (_loadingSession == session) {
      _refreshAgain = true;
      return;
    }
    _loadingSession = session;
    try {
      final rows = await loadUnread(user);
      if (_session != session) return;
      for (final notification in rows) {
        receive(notification);
      }
    } catch (_) {
      // Realtime and the next reconnect or resume can deliver unread notices.
    } finally {
      if (_loadingSession == session) {
        _loadingSession = null;
        if (_refreshAgain) {
          _refreshAgain = false;
          unawaited(refresh());
        }
      }
      _schedule();
    }
  }

  void receive(NotificationModel notification) {
    if (notification.userId != _userId ||
        notification.id.isEmpty ||
        notification.goodsRecoveryId?.isNotEmpty != true) {
      return;
    }
    if (notification.isRead) {
      _pending.remove(notification.id);
      _handled.add(notification.id);
      return;
    }
    if (_handled.contains(notification.id)) return;
    _pending[notification.id] = notification;
    _schedule();
  }

  void _schedule() {
    if (_scheduled || _route != null || _pending.isEmpty) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      unawaited(_present());
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _present() async {
    final state = WidgetsBinding.instance.lifecycleState;
    final navigator = navigatorKey?.currentState;
    final user = _userId;
    if (user == null ||
        navigator == null ||
        !navigator.mounted ||
        _pending.isEmpty ||
        _route != null ||
        !isVisible(state)) {
      return;
    }

    final session = _session;
    final unread = _pending.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final recoveryId = unread.first.goodsRecoveryId!;
    final batch = unread
        .where((notice) => notice.goodsRecoveryId == recoveryId)
        .toList();
    final ids = batch.map((notice) => notice.id).toList();
    for (final id in ids) {
      _pending.remove(id);
      _handled.add(id);
    }
    final route = ModalBottomSheetRoute<DriverRecoveryNoticeAction>(
      builder: (_) => DriverGoodsRecoveryNoticeSheet(
        notification: batch.last,
        loadCase: loadCase,
      ),
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      isDismissible: false,
      requestFocus: true,
      backgroundColor: DriverColors.bgCard,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    );
    _route = route;
    try {
      final action = await navigator.push(route);
      if (action == null || _session != session) return;
      if (action == DriverRecoveryNoticeAction.openCase) openCase(recoveryId);
      try {
        await acknowledge(ids, user).timeout(const Duration(seconds: 8));
      } catch (_) {
        // The notice stays unread on the server if acknowledgement fails.
      }
    } finally {
      _route = null;
      _schedule();
    }
  }

  void dispose() => setUser(null);
}
