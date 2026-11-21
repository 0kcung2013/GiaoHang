import 'package:giaohang_domain/giaohang_domain.dart';

String businessDay(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String businessDate(dynamic value) {
  final date = DateTime.tryParse('$value');
  if (date == null) return '—';
  final local = VietnamTime.toWallClock(date);
  return '${businessDay(local)} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String businessEventLabel(dynamic value) => switch (value) {
  'order_created' => 'Tạo đơn doanh nghiệp',
  'payment_failed' => 'Thanh toán chưa thành công',
  'membership_invite' => 'Mời nhân viên',
  'membership_accept' => 'Tham gia doanh nghiệp',
  'membership_decline' => 'Từ chối lời mời',
  'membership_revoke' => 'Thu hồi nhân viên',
  'wallet_entry' => 'Ghi nhận giao dịch',
  'wallet_state_changed' => 'Cập nhật giao dịch',
  _ => 'Biến động ví doanh nghiệp',
};

String businessOrderStatus(dynamic value) => switch (value) {
  'pending' => 'Tìm tài xế',
  'confirmed' => 'Đã xác nhận',
  'assigned' => 'Đã có tài xế',
  'picking_up' => 'Đang lấy hàng',
  'delivering' => 'Đang giao',
  'delivered' => 'Đã giao',
  'cancelled' => 'Đã hủy',
  _ => '$value',
};
