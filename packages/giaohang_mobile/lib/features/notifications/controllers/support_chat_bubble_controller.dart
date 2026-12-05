import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/services/notification_service.dart';

class SupportChatBubbleController extends ChangeNotifier {
  static const enabledPrefKey = 'gh_support_bubble_enabled';
  static const dxPrefKey = 'gh_support_bubble_dx';
  static const dyPrefKey = 'gh_support_bubble_dy';

  static const messageTypes = <String>{
    NotificationTypes.riskReportMessage,
    NotificationTypes.supportTicketMessage,
  };

  bool _bubbleEnabled = true;
  Offset? _savedOffset;
  final Map<String, NotificationModel> _unreadById =
      <String, NotificationModel>{};
  final _openConversations = <Object>{};
  bool _disposed = false;

  bool get bubbleEnabled => _bubbleEnabled;
  Offset? get savedOffset => _savedOffset;
  int get unreadCount => _unreadById.length;
  bool get hasOpenConversation => _openConversations.isNotEmpty;

  void setConversationOpen(Object conversation, bool open) {
    final wasOpen = hasOpenConversation;
    if (open) {
      _openConversations.add(conversation);
    } else {
      _openConversations.remove(conversation);
    }
    if (wasOpen != hasOpenConversation) _notify();
  }

  NotificationModel? get latestUnread {
    if (_unreadById.isEmpty) return null;
    final items = _unreadById.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items.first;
  }

  static bool _isIncomingSupportMessage(NotificationModel notification) =>
      messageTypes.contains(notification.type) &&
      (notification.supportTicketId?.isNotEmpty == true ||
          notification.riskReportId?.isNotEmpty == true);

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      final enabled = prefs.getBool(enabledPrefKey);
      final dx = prefs.getDouble(dxPrefKey);
      final dy = prefs.getDouble(dyPrefKey);
      var changed = false;
      if (enabled != null &&
          enabled != _bubbleEnabled &&
          (enabled || _unreadById.isEmpty)) {
        _bubbleEnabled = enabled;
        changed = true;
      }
      if (dx != null && dy != null) {
        final loaded = Offset(dx, dy);
        if (_savedOffset != loaded) {
          _savedOffset = loaded;
          changed = true;
        }
      }
      if (changed) _notify();
    } catch (_) {
      // Ignore storage errors in isolated widget tests.
    }
  }

  Future<void> setBubbleEnabled(bool enabled) async {
    if (_bubbleEnabled == enabled) return;
    _bubbleEnabled = enabled;
    _notify();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(enabledPrefKey, enabled);
    } catch (_) {}
  }

  Future<void> saveOffset(Offset offset) async {
    _savedOffset = offset;
    _notify();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(dxPrefKey, offset.dx);
      await prefs.setDouble(dyPrefKey, offset.dy);
    } catch (_) {}
  }

  void resetSessionState() {
    _unreadById.clear();
    _notify();
  }

  void seedUnreadMessages(Iterable<NotificationModel> items) {
    var changed = false;
    for (final item in items) {
      if (!item.isRead &&
          _isIncomingSupportMessage(item) &&
          !_unreadById.containsKey(item.id)) {
        _unreadById[item.id] = item;
        changed = true;
      }
    }
    if (changed) {
      if (!_bubbleEnabled) unawaited(setBubbleEnabled(true));
      _notify();
    }
  }

  void handleNotificationEvent(NotificationModel notification) {
    if (notification.isRead || !_isIncomingSupportMessage(notification)) {
      removeUnreadMessages([notification.id]);
      return;
    }
    if (_unreadById.containsKey(notification.id)) return;
    _unreadById[notification.id] = notification;
    // Tin mới từ CSKH tự hiện lại icon nếu người dùng đã ẩn.
    if (!_bubbleEnabled) unawaited(setBubbleEnabled(true));
    _notify();
  }

  List<String> unreadIdsForCase(NotificationModel target) => _unreadById.values
      .where(
        (item) => target.supportTicketId != null
            ? item.supportTicketId == target.supportTicketId
            : item.supportTicketId == null &&
                  item.riskReportId == target.riskReportId,
      )
      .map((item) => item.id)
      .toList();

  void removeUnreadMessages(Iterable<String> ids) {
    var changed = false;
    for (final id in ids) {
      if (_unreadById.remove(id) != null) changed = true;
    }
    if (changed) _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
