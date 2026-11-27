import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/customer_providers.dart';

/// Hydrate trạng thái hoạt động từ server mà không thay đổi lựa chọn của tài xế.
/// Các lần đồng bộ hồ sơ trong phiên không chạy lại bước khởi động này.
final driverColdStartAvailabilityProvider = FutureProvider.family<void, String>(
  (ref, userId) async {
    await ref.read(driverByUserIdProvider(userId).future);
  },
);
