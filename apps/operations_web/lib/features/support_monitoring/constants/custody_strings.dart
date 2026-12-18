/// Chuỗi hiển thị cho khung xử lý "Mất GPS khi đang giữ hàng".
abstract final class CustodyStrings {
  /// Tiền tố ghi chú nội bộ. Đổi giá trị sẽ làm mất liên kết với ghi chú cũ.
  static const verdictMarker = '[Kết luận xác minh]';
  static const adminMarker = '[Đã báo Admin]';

  /// Tin hệ thống nội bộ do cron server ghi (migration 20261218060439).
  static const reminder30Marker = '[Nhắc phút 30]';
  static const reminder60Marker = '[Nhắc phút 60]';
  static String remindedAt(DateTime at) =>
      'Hệ thống đã nhắc CSKH và Admin lúc ${hm(at)}.';

  static const verdictSafe = 'Hàng an toàn';
  static const verdictUnreachable = 'Chưa liên lạc được';
  static const verdictSuspected = 'Nghi chiếm giữ';
  static const verdictSafeHint = 'Liên lạc được, tài xế tiếp tục giao';
  static const verdictUnreachableHint = 'Giữ vụ việc mở, chờ bước kế';
  static const verdictSuspectedHint = 'Mở hồ sơ truy thu cho đơn này';

  static const escalationTitle = 'Các bước xử lý theo thời gian';
  static const escalationSubtitle = 'tính từ lúc phát hiện';
  static const stopped = 'Đã xác minh hàng an toàn, dừng các bước leo thang.';
  static const detectedResult = 'Tạo vụ việc, giữ tài xế';
  static const customerOnly = 'Đã báo khách · chưa báo Admin';
  static const adminOnly = 'Đã báo Admin · chưa báo khách';
  static const notifiedBoth = 'Đã báo khách và Admin';
  static const skipped = 'Không cần';

  static String stepTitle(int index) => switch (index) {
    0 => 'Hệ thống phát hiện',
    1 => 'Gọi tài xế xác minh',
    2 => 'Báo khách và Admin',
    _ => 'Gợi ý lập truy thu',
  };

  static String contactedAt(DateTime time) => 'Đã liên hệ ${hm(time)}';
  static String minuteLabel(int minute, DateTime due) =>
      minute == 0 ? 'Phút 0 · ${hm(due)}' : 'Phút $minute · ${hm(due)}';
  static String overdueBy(Duration late) =>
      'Bước hiện tại đã quá hạn ${_duration(late)}.';
  static String dueIn(Duration left) => 'Bước hiện tại còn ${_duration(left)}.';

  static const callDriverHelp =
      'Gọi hoặc nhắn tài xế ở kênh Tài xế. Tin nhắn hoặc ghi chú cuộc gọi đầu tiên sẽ đánh dấu bước này.';
  static const notifyHelp =
      'Trả lời ở kênh Khách để báo tình hình, rồi ghi lại việc đã báo Admin.';
  static const recoveryHelp =
      'Chưa xác minh được hàng sau 60 phút: ghi kết luận, nếu nghi chiếm giữ thì lập truy thu.';

  static const openDriverChannel = 'Mở kênh Tài xế';
  static const openCustomerChannel = 'Báo khách';
  static const recordAdmin = 'Ghi đã báo Admin';
  static const adminNoteBody =
      'Vụ việc mất GPS khi đang giữ hàng, CSKH đã báo Admin theo dõi.';
  static const goToVerdict = 'Ghi kết luận';

  static const verdictTitle = 'Kết luận xác minh';
  static const verdictRequired = 'bắt buộc trước khi kết thúc kênh Tài xế';
  static const verdictNone = 'chưa ghi kết luận';
  static String verdictRecorded(DateTime at) => 'đã ghi ${hm(at)}';
  static const notePlaceholder =
      'Căn cứ: đã gọi mấy lần, tài xế nói gì, hàng đang ở đâu...';
  static const saveVerdict = 'Lưu kết luận';
  static const needAssignment =
      'Nhận xử lý kênh Tài xế để ghi việc đã làm và kết luận.';
  static const closeHint =
      'Sau khi có kết luận Hàng an toàn hoặc Nghi chiếm giữ, bấm Kết thúc ở đầu hồ sơ.';
  static const closeBlocked =
      'Cần ghi kết luận xác minh "Hàng an toàn" hoặc "Nghi chiếm giữ" trước khi kết thúc kênh Tài xế.';
  static const saveError = 'Chưa lưu được. Vui lòng thử lại.';
  static const loadError = 'Chưa tải được ghi chú của kênh Tài xế.';

  static String hm(DateTime time) {
    final local = time.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}';
  }

  static String _duration(Duration d) {
    final minutes = d.inMinutes < 1 ? 1 : d.inMinutes;
    if (minutes < 60) return '$minutes phút';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours giờ' : '$hours giờ $rest phút';
  }
}
