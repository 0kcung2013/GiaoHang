import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mobile_app_role.dart';
import '../assistant_strings.dart';

/// Captures a compact, privacy-safe token describing the active GoRouter screen.
String? captureAssistantScreenContext(BuildContext context) {
  try {
    return screenContextFromUri(GoRouterState.of(context).uri);
  } catch (_) {
    return null;
  }
}

String? screenContextFromUri(Uri uri) {
  final path = uri.path;
  if (path == '/customer-home') {
    final tab = uri.queryParameters['tab'];
    final code = uri.queryParameters['code']?.trim();
    if (tab == 'tracking') {
      return (code != null && code.isNotEmpty) ? 'tracking:$code' : 'tracking';
    }
    if (tab == 'orders') return 'orders';
    if (tab == 'account') return 'account';
    return 'customer_home';
  }
  if (path == '/driver-violations') return 'driver_violations';
  if (path == '/driver-pending') return 'driver_pending';
  if (path == '/driver-home') return 'driver_home';
  if (path == '/employee-invitations') return 'employee_invitations';
  if (path == '/create-order') return 'create_order';
  return null;
}

/// Human-readable Vietnamese label for displaying the active context chip.
String? assistantScreenContextLabel(String? screenContext) {
  final raw = screenContext?.trim();
  if (raw == null || raw.isEmpty || raw == 'help_center') return null;
  if (raw.startsWith('tracking:')) {
    final code = raw.substring('tracking:'.length).trim();
    return code.isEmpty ? 'Theo dõi đơn hàng' : 'Theo dõi đơn $code';
  }
  return switch (raw) {
    'tracking' => 'Theo dõi đơn hàng',
    'orders' => 'Danh sách đơn hàng',
    'account' => 'Tài khoản & Ví',
    'create_order' => 'Tạo đơn hàng',
    'customer_home' => 'Trang chủ khách hàng',
    'driver_home' => 'Trang chủ tài xế',
    'driver_violations' => 'Điểm vi phạm tài xế',
    'driver_pending' => 'Chờ duyệt hồ sơ KYC',
    'employee_invitations' => 'Lời mời doanh nghiệp',
    _ => null,
  };
}

/// Tailors and prioritizes quick prompt chips based on the active screen context.
List<String> contextualQuickPrompts(MobileAppRole role, String? screenContext) {
  final base = List<String>.from(AssistantStrings.quickPromptsFor(role));
  final raw = screenContext?.trim() ?? '';
  if (raw.isEmpty) return base;

  if (raw.startsWith('tracking:')) {
    final code = raw.substring('tracking:'.length).trim();
    if (code.isNotEmpty) {
      return ['Đơn $code đang ở đâu?', ...base];
    }
  }

  String? priority;
  if (raw == 'account') {
    priority = role == MobileAppRole.driver
        ? 'Kiểm tra ví và thu nhập hôm nay'
        : 'Kiểm tra số dư ví của tôi';
  } else if (raw == 'driver_violations' && role == MobileAppRole.driver) {
    priority = 'Điểm vi phạm của tôi còn bao lâu hết hạn?';
  } else if (raw == 'driver_pending' && role == MobileAppRole.driver) {
    priority = 'Hồ sơ KYC của tôi đang ở trạng thái nào?';
  } else if (raw == 'orders' && role == MobileAppRole.driver) {
    priority = 'Đơn đang giao của tôi';
  }

  if (priority != null && base.remove(priority)) {
    return [priority, ...base];
  }
  return base;
}
