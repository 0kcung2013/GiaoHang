import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class CustomerOrderFeedbackWindow {
  static const duration = Duration(days: 7);
  static const expiredCode = 'CUSTOMER_ORDER_FEEDBACK_EXPIRED';
  static const expiredMessage = 'Đã hết hạn đánh giá và báo sự cố.';

  static DateTime? deadline(DateTime? deliveredAt) =>
      deliveredAt?.add(duration);

  static bool isOpen(DateTime? deliveredAt) =>
      deadline(deliveredAt)?.isAfter(DateTime.now()) ?? false;
}

final customerOrderFeedbackOpenProvider = Provider.autoDispose
    .family<bool, DateTime?>((ref, deliveredAt) {
      final deadline = CustomerOrderFeedbackWindow.deadline(deliveredAt);
      if (deadline == null) return false;
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) return false;
      final timer = Timer(remaining, ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      return true;
    });
