import 'package:giaohang_domain/giaohang_domain.dart';

const reviewTitle = 'Đánh giá xấu';
const reviewScopes = {
  'active': 'Cần xử lý',
  'mine': 'Của tôi',
  'new': 'Chưa nhận',
  'closed': 'Đã kết luận',
  'appeals': 'Kháng cáo',
};
const reviewStates = {
  'new': 'Chưa nhận',
  'investigating': 'Đang xác minh',
  'waiting_customer': 'Chờ khách phản hồi',
  'waiting_driver': 'Chờ tài xế phản hồi',
  'closed': 'Đã kết luận',
};
const reviewDirections = {
  'customer_to_driver': 'Khách → Tài xế',
  'driver_to_customer': 'Tài xế → Khách',
};
const reviewCategories = {
  'other': 'Khác',
  'missing_goods': 'Nghi mất hoặc giữ hàng',
  'damaged_goods': 'Hàng hư hỏng',
  'late': 'Giao chậm',
  'conduct': 'Thái độ',
  'contact': 'Liên lạc',
};
const reviewOutcomes = {
  'confirmed': 'Xác nhận phản ánh',
  'not_confirmed': 'Không xác nhận phản ánh',
  'insufficient': 'Chưa đủ căn cứ',
};
const reviewAppeals = {
  'pending': 'Đang xem xét kháng cáo',
  'upheld': 'Giữ nguyên vi phạm',
  'revoked': 'Đã gỡ vi phạm',
};
const reviewEvents = {
  'claim': 'Nhận xử lý',
  'transfer': 'Chuyển phụ trách',
  'state': 'Đổi trạng thái',
  'classify': 'Phân loại',
  'conclude': 'Lưu kết luận',
  'reopen': 'Mở lại hồ sơ',
  'adjust_points': 'Điều chỉnh điểm',
  'conversation': 'Mở trao đổi riêng',
  'appeal': 'Gửi kháng cáo',
  'resolve_appeal': 'Giải quyết kháng cáo',
  'note': 'Ghi chú nội bộ',
};
const reviewTags = {
  'on_time': 'Đúng giờ',
  'friendly': 'Thân thiện',
  'careful': 'Cẩn thận',
  'easy_contact': 'Dễ liên hệ',
  'a_bit_late': 'Hơi trễ',
  'bad_attitude': 'Thái độ chưa tốt',
};

String reviewMoney(int value) => '${formatVndDigits(value)} ₫';

String reviewDay(DateTime value) => '${_two(value.day)}/${_two(value.month)}';
String _two(int value) => value.toString().padLeft(2, '0');

String reviewDate(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return '—';
  final local = date.toUtc().add(const Duration(hours: 7));
  return '${_two(local.hour)}:${_two(local.minute)} · ${reviewDay(local)}/${local.year}';
}

String reviewError(Object? error) {
  final message = error.toString();
  if (message.contains('REVIEW_CHANGED') ||
      message.contains('REVIEW_WALLET_CHANGED')) {
    return 'Dữ liệu vừa thay đổi. Hãy tải lại hồ sơ rồi kiểm tra trước khi lưu.';
  }
  if (message.contains('REVIEW_WALLET_HELD')) {
    return 'Đơn còn tiền giữ. Hãy đối soát ở hồ sơ Sự cố trước khi ghi nợ.';
  }
  if (message.contains('REVIEW_LOSS_INVALID')) {
    return 'Kiểm tra ảnh lấy hàng, tài xế phụ trách và giá trị hàng trước khi ghi nợ.';
  }
  if (message.contains('REVIEW_LOSS_ALREADY_RECORDED')) {
    return 'Đơn đã có bút toán bồi hoàn. Hãy kiểm tra giao dịch đã ghi.';
  }
  return 'Không lưu được thay đổi. Vui lòng kiểm tra hồ sơ và thử lại.';
}
