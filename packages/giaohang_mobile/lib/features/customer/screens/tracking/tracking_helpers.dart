part of 'tracking_screen.dart';

class _TimelineStep {
  final String title;
  final String time;
  final String description;
  final bool current;

  const _TimelineStep({
    required this.title,
    required this.time,
    required this.description,
    required this.current,
  });
}

List<_TimelineStep> _timelineSteps(
  OrderModel order,
  List<OrderStatusLogModel> logs,
) {
  final logsByStatus = _latestLogByStatus(logs);
  final currentStatus = order.effectiveStatusAt(DateTime.now());
  return _timelineStatuses(order, currentStatus, logsByStatus).map((status) {
    final log = logsByStatus[status];
    return _TimelineStep(
      title: _statusLabel(status),
      time: _formatOrderDateTime(
        log?.createdAt ?? _timeForStatus(order, status),
      ),
      description: status == 'cancelled'
          ? _cancelledDescription(order, log)
          : _stepDescription(status, log),
      current:
          status == currentStatus &&
          !const {'cancelled', 'delivered', 'returned'}.contains(status),
    );
  }).toList();
}

List<String> _timelineStatuses(
  OrderModel order,
  String status,
  Map<String, OrderStatusLogModel> logs,
) {
  final deliveryIndex = _deliveryMilestones.indexOf(status);
  if (deliveryIndex >= 0) {
    return _deliveryMilestones.take(deliveryIndex + 1).toList();
  }

  final returnIndex = _returnMilestones.indexOf(status);
  if (returnIndex >= 0) {
    return [..._deliveryMilestones, ..._returnMilestones.take(returnIndex + 1)];
  }

  if (status == 'delivered') {
    return [
      ..._deliveryMilestones,
      ..._returnMilestones.where(logs.containsKey),
      status,
    ];
  }

  // For interrupted orders, only include earlier stages backed by the order
  // itself or its status history.
  return [
    'pending',
    ..._deliveryMilestones
        .skip(1)
        .where((stage) => stage == order.status || logs.containsKey(stage)),
    ..._returnMilestones.where(logs.containsKey),
    status,
  ];
}

Map<String, OrderStatusLogModel> _latestLogByStatus(
  List<OrderStatusLogModel> logs,
) {
  final result = <String, OrderStatusLogModel>{};
  for (final log in logs) {
    result[log.status] = log;
  }
  return result;
}

String _stepDescription(String status, OrderStatusLogModel? log) {
  final description = log?.displayDescription?.trim();
  if (description != null &&
      description.isNotEmpty &&
      !containsUtf8Mojibake(description)) {
    return description;
  }
  return _statusDescription(status);
}

String _cancelledDescription(OrderModel order, OrderStatusLogModel? log) {
  final note = order.statusNote?.trim();
  if (note != null && note.isNotEmpty) {
    final repairedNote = repairUtf8Mojibake(note);
    if (!containsUtf8Mojibake(repairedNote)) return repairedNote;
  }

  final logDescription = log?.displayDescription?.trim();
  if (logDescription != null &&
      logDescription.isNotEmpty &&
      !containsUtf8Mojibake(logDescription)) {
    return logDescription;
  }

  return _statusDescription('cancelled');
}

DateTime _timeForStatus(OrderModel order, String status) {
  return switch (status) {
    'pending' => order.createdAt,
    'picking_up' => order.actualPickedUpAt ?? _bestStatusTime(order),
    'delivered' => order.actualDeliveredAt ?? _bestStatusTime(order),
    'cancelled' => order.cancelledAt ?? _bestStatusTime(order),
    'assignment_timeout' =>
      order.assignmentTimedOutAt ??
          (order.canWaitForDriver
              ? order.assignmentDeadline
              : _bestStatusTime(order)),
    _ => _bestStatusTime(order),
  };
}

DateTime _bestStatusTime(OrderModel order) {
  if (order.updatedAt.millisecondsSinceEpoch > 0) return order.updatedAt;
  return order.createdAt;
}

String _formatOrderDateTime(DateTime value) {
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  final vietnam = VietnamTime.toWallClock(value);
  final hour = twoDigits(vietnam.hour);
  final minute = twoDigits(vietnam.minute);
  final day = twoDigits(vietnam.day);
  final month = twoDigits(vietnam.month);
  return '$hour:$minute · $day/$month/${vietnam.year}';
}

String _trackingCodeLabel(OrderModel order) {
  if (order.trackingCode.isNotEmpty) return order.trackingCode;
  final id = order.id;
  return '#${id.length <= 8 ? id : id.substring(0, 8)}';
}

String _statusLabel(String status) {
  return switch (status) {
    'pending' => 'Đơn hàng đã đặt',
    'confirmed' => 'Đã xác nhận',
    'assigned' => 'Tài xế đã nhận đơn',
    'picking_up' => 'Tài xế đang lấy hàng',
    'delivering' => 'Đang giao đến',
    'delivered' => 'Giao hàng thành công',
    'return_approved' => 'Đã duyệt hoàn hàng',
    'returning' => 'Tài xế đang hoàn hàng',
    'returned' => 'Đã hoàn hàng',
    'cancelled' => 'Đã huỷ',
    'assignment_timeout' => 'Chưa có tài xế',
    'risk_hold' => 'Đang tạm giữ',
    _ => 'Không rõ',
  };
}

String _statusDescription(String status) {
  return switch (status) {
    'pending' => 'Đơn hàng đã được tạo và đang chờ xử lý.',
    'confirmed' => 'Đơn hàng đã được xác nhận.',
    'assigned' => 'Tài xế đã nhận đơn và đang đến điểm lấy hàng.',
    'picking_up' => 'Tài xế đang lấy hàng từ điểm gửi.',
    'delivering' => 'Tài xế đang mang hàng đến địa chỉ giao.',
    'delivered' => 'Đơn hàng đã được giao thành công.',
    'return_approved' => 'CSKH đã xác nhận điểm hoàn và chi phí.',
    'returning' => 'Tài xế đang đưa kiện hàng về điểm hoàn.',
    'returned' => 'Kiện hàng đã được bên nhận hoàn tiếp nhận.',
    'cancelled' => 'Đơn hàng đã bị huỷ.',
    'assignment_timeout' => 'Chưa có tài xế nhận đơn trong thời gian quy định.',
    'risk_hold' => 'Đơn hàng đang tạm giữ để CSKH xử lý sự cố.',
    _ => 'Trạng thái đơn hàng đã được cập nhật.',
  };
}

bool _shouldShowAssignedDriver(String status) {
  return _statusOrder.contains(status) &&
      _statusOrder.indexOf(status) >= _statusOrder.indexOf('assigned');
}

String _serviceTypeLabel(String value) {
  return switch (value) {
    'express' => 'Hoả tốc',
    'fragile' => 'Dễ vỡ',
    'document' => 'Tài liệu',
    _ => 'Tiêu chuẩn',
  };
}

String _paymentMethodLabel(String value) {
  return switch (value) {
    'card' => 'Thẻ',
    'wallet' => 'Ví',
    _ => 'Tiền mặt',
  };
}

String _priceText(OrderModel order) {
  final amount = order.totalPrice ?? order.deliveryFee;
  if (amount <= 0) return 'Chưa tính phí';
  return formatVnd(amount);
}

String _joinNonEmpty(List<String?> values) {
  return values
      .map((value) => value?.trim() ?? '')
      .where((value) => value.isNotEmpty)
      .join(' · ');
}

const List<String> _deliveryMilestones = [
  'pending',
  'confirmed',
  'assigned',
  'picking_up',
  'delivering',
];

const List<String> _returnMilestones = [
  'return_approved',
  'returning',
  'returned',
];

const List<String> _statusOrder = [
  ..._deliveryMilestones,
  ..._returnMilestones,
  'delivered',
];

bool _shouldShowOrderMap(OrderModel order) {
  if (!_shouldShowAssignedDriver(order.status)) return false;
  if (TrackingMapPhase.fromStatus(order.status).isReturn) return true;
  if (order.pickupLat == 0 && order.pickupLng == 0) return false;
  if (order.deliveryLat == 0 && order.deliveryLng == 0) return false;
  return true;
}
