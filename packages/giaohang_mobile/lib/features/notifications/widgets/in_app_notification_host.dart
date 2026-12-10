import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../../driver/violations/driver_goods_recovery_notices.dart';
import '../../driver/violations/driver_violation_repository.dart';
import '../controllers/support_chat_bubble_controller.dart';
import '../notification_strings.dart';
import 'notification_case_link.dart';
import 'support_chat_bubble_scope.dart';

/// Hiển thị lối tắt tới tin nhắn CSKH chưa đọc và lưu vị trí kéo thả.
class InAppNotificationHost extends StatefulWidget {
  const InAppNotificationHost({
    required this.child,
    this.navigatorKey,
    this.incomingStream,
    this.initialUnreadMessages,
    this.onOpenNotification,
    this.onOpenGoodsRecovery,
    super.key,
  });

  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;
  final Stream<NotificationModel>? incomingStream;
  final List<NotificationModel>? initialUnreadMessages;
  final ValueChanged<String>? onOpenGoodsRecovery;
  final Future<bool> Function(
    BuildContext context,
    NotificationModel notification,
  )?
  onOpenNotification;

  @override
  State<InAppNotificationHost> createState() => _InAppNotificationHostState();
}

class _InAppNotificationHostState extends State<InAppNotificationHost>
    with WidgetsBindingObserver {
  static const double _bubbleDimension = 56;
  static const double _edgeMargin = 12;
  static const double _hideTargetWidth = 124;
  static const double _hideTargetHeight = 76;

  final _controller = SupportChatBubbleController();
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<NotificationModel>? _testStreamSubscription;
  RealtimeChannel? _channel;
  DriverGoodsRecoveryNotices? _recoveryNotices;
  String? _subscribedUserId;
  bool _opening = false;
  bool _isDragging = false;
  bool _overHideTarget = false;
  Offset? _liveDragOffset;

  bool get _showBubble =>
      _controller.bubbleEnabled &&
      !_opening &&
      !_controller.hasOpenConversation &&
      _controller.unreadCount > 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    unawaited(_controller.loadPreferences());

    if (widget.initialUnreadMessages != null) {
      _controller.seedUnreadMessages(widget.initialUnreadMessages!);
    }
    if (widget.incomingStream != null) {
      _testStreamSubscription = widget.incomingStream!.listen(
        _controller.handleNotificationEvent,
      );
      return;
    }
    _attachSupabase();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    // Conversations can mount or unmount while the navigator is building.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onControllerChanged(),
      );
      return;
    }
    setState(() {
      if (_isDragging && !_showBubble) {
        _isDragging = false;
        _overHideTarget = false;
        _liveDragOffset = null;
      }
    });
  }

  void _attachSupabase() {
    SupabaseClient client;
    try {
      client = Supabase.instance.client;
    } catch (_) {
      return;
    }
    if (widget.onOpenGoodsRecovery case final open?) {
      final service = NotificationService(client: client);
      final violations = DriverViolationRepository(client);
      _recoveryNotices = DriverGoodsRecoveryNotices(
        navigatorKey: widget.navigatorKey,
        loadUnread: service.getUnreadGoodsRecoveryNotices,
        loadCase: (id) async =>
            (await violations.fetch(id: id)).items.firstOrNull,
        acknowledge: (ids, user) async {
          await _markAsRead(ids, user);
        },
        openCase: open,
      );
      WidgetsBinding.instance.addObserver(this);
    }
    _syncUserSubscription(client, client.auth.currentUser?.id);
    _authSubscription = client.auth.onAuthStateChange.listen((state) {
      if (!mounted) return;
      _syncUserSubscription(client, state.session?.user.id);
    });
  }

  void _syncUserSubscription(SupabaseClient client, String? userId) {
    if (_subscribedUserId == userId) return;
    _unsubscribeChannel(client);
    _subscribedUserId = userId;
    _recoveryNotices?.setUser(userId);
    _controller.resetSessionState();
    if (userId == null || userId.isEmpty) return;

    unawaited(_loadExistingUnread(client, userId));

    _channel = client
        .channel('support_message_bubble:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            if (!mounted || _subscribedUserId != userId) return;
            _invalidateProviders(userId);
            final record = payload.newRecord;
            if (record.isEmpty) return;
            final notification = NotificationModel.fromJson(
              Map<String, dynamic>.from(record),
            );
            _controller.handleNotificationEvent(notification);
            _recoveryNotices?.receive(notification);
          },
        )
        .subscribe((status, _) {
          if (mounted &&
              _subscribedUserId == userId &&
              status == RealtimeSubscribeStatus.subscribed) {
            unawaited(_recoveryNotices?.refresh());
          }
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (DriverGoodsRecoveryNotices.isVisible(state)) {
      unawaited(_recoveryNotices?.refresh());
    }
  }

  Future<void> _loadExistingUnread(SupabaseClient client, String userId) async {
    try {
      final rows = await client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .eq('is_read', false)
          .inFilter('type', SupportChatBubbleController.messageTypes.toList())
          .order('created_at', ascending: false)
          .limit(30);
      if (!mounted || _subscribedUserId != userId) return;
      final items = List<Map<String, dynamic>>.from(
        rows,
      ).map(NotificationModel.fromJson).where((item) => !item.isRead);
      _controller.seedUnreadMessages(items);
    } catch (_) {
      // Keep Realtime stream active even if initial query fails.
    }
  }

  void _unsubscribeChannel(SupabaseClient client) {
    final existing = _channel;
    _channel = null;
    if (existing != null) {
      unawaited(client.removeChannel(existing));
    }
  }

  void _invalidateProviders(String userId) {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      container.invalidate(notificationsProvider(userId));
      container.invalidate(unreadNotificationCountProvider(userId));
    } catch (_) {
      // Widget test may render without ProviderScope.
    }
  }

  Future<void> _openActiveChat() async {
    final notification = _controller.latestUnread;
    if (_opening || notification == null) return;
    setState(() => _opening = true);

    final relatedIds = _controller.unreadIdsForCase(notification);
    final userId = _subscribedUserId;
    try {
      final navContext = widget.navigatorKey?.currentContext ?? context;
      if (!navContext.mounted) return;
      final open = widget.onOpenNotification;
      final opening = open != null
          ? open(navContext, notification)
          : openNotificationCase(navContext, notification);
      final opened = await opening;
      if (opened && mounted && _subscribedUserId == userId) {
        final saved = await _markAsRead(relatedIds, userId);
        if (saved && mounted && _subscribedUserId == userId) {
          _controller.removeUnreadMessages(relatedIds);
        }
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<bool> _markAsRead(List<String> ids, String? userId) async {
    if (userId == null || ids.isEmpty) return true;
    try {
      await NotificationService().markNotificationsAsRead(ids, userId);
      if (mounted && _subscribedUserId == userId) _invalidateProviders(userId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Offset _clampOffset(Offset raw, Size viewport, EdgeInsets padding) {
    final minX = padding.left + _edgeMargin;
    final maxX = math.max(
      minX,
      viewport.width - padding.right - _bubbleDimension - _edgeMargin,
    );
    final minY = padding.top + _edgeMargin;
    final maxY = math.max(
      minY,
      viewport.height - padding.bottom - _bubbleDimension - _edgeMargin,
    );
    return Offset(raw.dx.clamp(minX, maxX), raw.dy.clamp(minY, maxY));
  }

  Offset _defaultOffset(Size viewport, EdgeInsets padding) {
    final raw = Offset(
      viewport.width - padding.right - _bubbleDimension - AppSpacing.lg,
      viewport.height - padding.bottom - _bubbleDimension - 148,
    );
    return _clampOffset(raw, viewport, padding);
  }

  Rect _hideTargetRect(Size viewport, EdgeInsets padding) {
    final left = (viewport.width - _hideTargetWidth) / 2;
    final top =
        viewport.height - padding.bottom - _hideTargetHeight - AppSpacing.xl2;
    return Rect.fromLTWH(left, top, _hideTargetWidth, _hideTargetHeight);
  }

  bool _intersectsHideTarget(
    Offset bubbleTopLeft,
    Size viewport,
    EdgeInsets padding,
  ) {
    final bubbleCenter =
        bubbleTopLeft +
        const Offset(_bubbleDimension / 2, _bubbleDimension / 2);
    final targetRect = _hideTargetRect(viewport, padding).inflate(18);
    return targetRect.contains(bubbleCenter);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recoveryNotices?.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    unawaited(_authSubscription?.cancel());
    unawaited(_testStreamSubscription?.cancel());
    if (_channel != null) {
      try {
        _unsubscribeChannel(Supabase.instance.client);
      } catch (_) {}
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final padding = MediaQuery.paddingOf(context);
    final showBubble = _showBubble;
    final unreadCount = _controller.unreadCount;

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final canLayout =
            viewport.width.isFinite &&
            viewport.height.isFinite &&
            viewport.width > 0 &&
            viewport.height > 0;
        final resolvedSaved = !canLayout
            ? Offset.zero
            : _clampOffset(
                _controller.savedOffset ?? _defaultOffset(viewport, padding),
                viewport,
                padding,
              );
        final currentOffset = _liveDragOffset ?? resolvedSaved;

        return Stack(
          fit: StackFit.expand,
          children: [
            SupportChatBubbleScope(
              controller: _controller,
              child: widget.child,
            ),
            if (showBubble && canLayout && _isDragging)
              Positioned.fromRect(
                rect: _hideTargetRect(viewport, padding),
                child: IgnorePointer(
                  child: AnimatedScale(
                    scale: _overHideTarget ? 1.1 : 1.0,
                    duration: AppDuration.fast,
                    child: DecoratedBox(
                      key: const Key('support-bubble-hide-target'),
                      decoration: BoxDecoration(
                        color: style.error.withValues(
                          alpha: _overHideTarget ? 0.96 : 0.86,
                        ),
                        borderRadius: style.radius.xl2,
                        border: Border.all(color: style.textOnDark, width: 2),
                        boxShadow: AppShadow.elevated,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.close_rounded,
                            color: style.textOnDark,
                            size: 26,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ẩn icon chat',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: style.textOnDark,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (showBubble && canLayout)
              Positioned(
                left: currentOffset.dx,
                top: currentOffset.dy,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (_) {
                    setState(() {
                      _isDragging = true;
                      _liveDragOffset = resolvedSaved;
                      _overHideTarget = false;
                    });
                  },
                  onPanUpdate: (details) {
                    final next = _clampOffset(
                      (_liveDragOffset ?? resolvedSaved) + details.delta,
                      viewport,
                      padding,
                    );
                    setState(() {
                      _liveDragOffset = next;
                      _overHideTarget = _intersectsHideTarget(
                        next,
                        viewport,
                        padding,
                      );
                    });
                  },
                  onPanEnd: (_) {
                    final finalOffset = _liveDragOffset ?? resolvedSaved;
                    final shouldHide = _intersectsHideTarget(
                      finalOffset,
                      viewport,
                      padding,
                    );
                    setState(() {
                      _isDragging = false;
                      _overHideTarget = false;
                      _liveDragOffset = null;
                    });
                    if (shouldHide) {
                      unawaited(_controller.setBubbleEnabled(false));
                    } else {
                      unawaited(_controller.saveOffset(finalOffset));
                    }
                  },
                  onPanCancel: () {
                    setState(() {
                      _isDragging = false;
                      _overHideTarget = false;
                      _liveDragOffset = null;
                    });
                  },
                  child: _SupportCircularBubble(
                    buttonKey: const Key('support-incoming-message-button'),
                    unreadCount: unreadCount,
                    dragging: _isDragging,
                    onPressed: () => unawaited(_openActiveChat()),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SupportCircularBubble extends StatelessWidget {
  const _SupportCircularBubble({
    required this.buttonKey,
    required this.unreadCount,
    required this.dragging,
    required this.onPressed,
  });

  final Key buttonKey;
  final int unreadCount;
  final bool dragging;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final badgeLabel = unreadCount > 99 ? '99+' : '$unreadCount';

    return Semantics(
      button: true,
      label: NotificationStrings.unreadSupportMessages(unreadCount),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: style.info,
            shape: const CircleBorder(),
            elevation: dragging ? 8 : 5,
            shadowColor: style.primary.withValues(alpha: 0.3),
            child: InkWell(
              key: buttonKey,
              onTap: dragging ? null : onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: 56,
                child: Icon(
                  Icons.support_agent_rounded,
                  color: style.textOnDark,
                  size: 27,
                ),
              ),
            ),
          ),
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: style.error,
                borderRadius: style.radius.full,
                border: Border.all(color: style.bgCard, width: 2),
              ),
              child: Text(
                badgeLabel,
                style: AppTextStyles.labelSmall.copyWith(
                  color: style.textOnDark,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
