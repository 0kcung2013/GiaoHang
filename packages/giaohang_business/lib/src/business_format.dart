import 'package:giaohang_domain/giaohang_domain.dart';

String businessDay(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

String businessWhen(Object? value, {bool timeOnly = false}) {
  final date = DateTime.tryParse('$value');
  if (date == null) return '—';
  final local = VietnamTime.toWallClock(date);
  final time = '${_two(local.hour)}:${_two(local.minute)}';
  return timeOnly ? time : '${businessDay(local)} $time';
}

String _two(int number) => number.toString().padLeft(2, '0');

String businessValue(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? '—' : text;
}

String businessOrderTitle(Map<String, dynamic> row) =>
    businessValue(row['tracking_code'] ?? row['id']);

bool businessOrderIsPersonal(Map<String, dynamic> row) =>
    row.containsKey('business_owner_id') && row['business_owner_id'] == null;

String businessOrderStatus(Object? status) => switch (status) {
  'pending' => 'Tìm tài xế',
  'confirmed' => 'Đã xác nhận',
  'assigned' => 'Đã có tài xế',
  'picking_up' => 'Đang lấy hàng',
  'delivering' => 'Đang giao',
  'delivered' => 'Đã giao',
  'risk_hold' => 'Tạm giữ',
  'return_approved' => 'Đã duyệt hoàn hàng',
  'returning' => 'Đang hoàn hàng',
  'returned' => 'Đã hoàn hàng',
  'cancelled' => 'Đã hủy',
  _ => 'Chưa xác định',
};

String businessPayment(Object? value) => switch (value) {
  'wallet' => 'Ví doanh nghiệp',
  'vnpay' => 'VNPAY',
  _ => 'Thu khi giao',
};

String businessCurrency(Object? amount) {
  final value = amount is num ? amount : num.tryParse('$amount');
  if (value == null) return '—';
  return '${value < 0 ? '−' : ''}${formatVndDigits(value.abs())} đ';
}

String foldBusinessSearch(String value) {
  var text = value
      .toLowerCase()
      .replaceAll(RegExp(r'[-‐‑‒–—−]'), '')
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '');
  const groups = {
    'a': 'àáảãạăằắẳẵặâầấẩẫậ',
    'e': 'èéẻẽẹêềếểễệ',
    'i': 'ìíỉĩị',
    'o': 'òóỏõọôồốổỗộơờớởỡợ',
    'u': 'ùúủũụưừứửữự',
    'y': 'ỳýỷỹỵ',
    'd': 'đ',
  };
  for (final group in groups.entries) {
    text = text.replaceAll(RegExp('[${group.value}]'), group.key);
  }
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String? businessTrackingQuery(String value) {
  final code = foldBusinessSearch(
    value,
  ).replaceAll(' ', '').replaceFirst(RegExp(r'[.…]+$'), '');
  final match = RegExp(r'^(gh)?([0-9]{3,})$').firstMatch(code);
  if (match == null) return null;
  return match[1] == null ? match[2] : 'GH-${match[2]}';
}

String businessTrackingSearch(String value) {
  final tracking = businessTrackingQuery(value);
  if (tracking != null) return tracking;
  final code = foldBusinessSearch(value).replaceAll(' ', '');
  final match = RegExp(r'^gh([0-9]+)$').firstMatch(code);
  return match == null ? value.trim() : 'GH-${match[1]}';
}

String businessPhoneSearch(String value) {
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (value.trimLeft().startsWith('+84') && digits.length > 2) {
    return digits.substring(2);
  }
  if (digits.startsWith('0') && digits.length == 10) {
    return digits.substring(1);
  }
  return digits;
}
