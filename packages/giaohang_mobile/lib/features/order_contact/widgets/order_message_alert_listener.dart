import 'dart:async';
import '../../../core/theme/mobile_ui_style.dart';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order_contact_message.dart';
import '../order_contact_strings.dart';
import '../services/order_message_alert_transport.dart';
import 'order_incoming_message_button.dart';

class OrderMessageAlertOrder {
  const OrderMessageAlertOrder({
    required this.orderId,
    required this.trackingCode,
    required this.stage,
  });

  final String orderId;
  final String trackingCode;
  final OrderContactStage stage;
}

/// Giữ subscription khi khách đang ở các tab chính và đưa tin tài xế lên một
/// thông báo nổi. Nhấn thông báo sẽ mở đúng chat của đơn tương ứng.
class OrderMessageAlertListener extends StatefulWidget {
  const OrderMessageAlertListener({
    super.key,
    required this.currentUserId,
    required this.activeOrders,
    required this.onOpenChat,
    required this.child,
    this.transport,
  });

  final String currentUserId;
  final List<OrderMessageAlertOrder> activeOrders;
  final ValueChanged<OrderMessageAlertOrder> onOpenChat;
  final Widget child;
  final OrderMessageAlertTransport? transport;

  @override
  State<OrderMessageAlertListener> createState() =>
      _OrderMessageAlertListenerState();
}

class _OrderMessageAlertListenerState extends State<OrderMessageAlertListener> {
  late final OrderMessageAlertTransport _transport;
  final Set<String> _shownMessageIds = <String>{};
  OverlayEntry? _messageButtonOverlay;
  OrderMessageAlertOrder? _latestUnreadOrder;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _transport =
        widget.transport ??
        SupabaseOrderMessageAlertTransport(
          client: Supabase.instance.client,
          currentUserId: widget.currentUserId,
        );
    unawaited(_connect());
  }

  Future<void> _connect() async {
    try {
      await _transport.connect(onMessage: _handleMessage);
    } catch (error) {
      debugPrint('[OrderMessageAlert] connect failed: $error');
    }
  }

  void _handleMessage(OrderContactMessage message) {
    if (!mounted ||
        message.senderId == widget.currentUserId ||
        !_shownMessageIds.add(message.id)) {
      return;
    }

    OrderMessageAlertOrder? matchingOrder;
    for (final order in widget.activeOrders) {
      if (order.orderId == message.orderId) {
        matchingOrder = order;
        break;
      }
    }
    if (matchingOrder == null) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final order = matchingOrder;
    _latestUnreadOrder = order;
    _unreadCount++;
    _showOrUpdateMessageButton();

    void openChat() {
      messenger.hideCurrentSnackBar();
      _openUnreadChat(order);
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 10),
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          padding: EdgeInsets.zero,
          elevation: 10,
          backgroundColor: MobileUiStyle.of(context).bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: MobileUiStyle.of(context).radius.lg,
            side: BorderSide(color: MobileUiStyle.of(context).border),
          ),
          content: _IncomingMessageCard(
            message: message.body,
            trackingCode: order.trackingCode,
            onOpen: openChat,
          ),
        ),
      );
  }

  void _showOrUpdateMessageButton() {
    final currentOverlay = _messageButtonOverlay;
    if (currentOverlay != null) {
      currentOverlay.markNeedsBuild();
      return;
    }

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        right: AppSpacing.lg,
        bottom: AppSpacing.bottomNavHeight + AppSpacing.xl,
        child: OrderIncomingMessageButton(
          buttonKey: const Key('customer-incoming-message-button'),
          unreadCount: _unreadCount,
          onPressed: _openUnreadChat,
          semanticLabel: OrderContactStrings.customerUnreadMessages(
            _unreadCount,
          ),
          tooltip: OrderContactStrings.viewNewMessages,
        ),
      ),
    );
    _messageButtonOverlay = entry;
    overlay.insert(entry);
  }

  void _openUnreadChat([OrderMessageAlertOrder? order]) {
    final targetOrder = order ?? _latestUnreadOrder;
    if (targetOrder == null) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    _messageButtonOverlay?.remove();
    _messageButtonOverlay = null;
    _latestUnreadOrder = null;
    _unreadCount = 0;
    widget.onOpenChat(targetOrder);
  }

  @override
  void dispose() {
    _messageButtonOverlay?.remove();
    _messageButtonOverlay = null;
    unawaited(_transport.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _IncomingMessageCard extends StatelessWidget {
  const _IncomingMessageCard({
    required this.message,
    required this.trackingCode,
    required this.onOpen,
  });

  final String message;
  final String trackingCode;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: MobileUiStyle.of(context).info.withValues(alpha: 0.12),
                borderRadius: MobileUiStyle.of(context).radius.md,
              ),
              child: Icon(
                Icons.forum_rounded,
                color: MobileUiStyle.of(context).info,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    OrderContactStrings.incomingDriverMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: MobileUiStyle.of(context).textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: MobileUiStyle.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    OrderContactStrings.orderLabel(trackingCode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: MobileUiStyle.of(context).textMuted,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            TextButton(
              onPressed: onOpen,
              style: TextButton.styleFrom(
                foregroundColor: MobileUiStyle.of(context).accentInk,
                minimumSize: const Size(48, 48),
                textStyle: AppTextStyles.labelMedium,
              ),
              child: const Text(OrderContactStrings.viewMessage),
            ),
          ],
        ),
      ),
    );
  }
}
