abstract final class RiskReportStrings {
  static String linkedMessages(int count) => '$count tin nhắn của đơn đính kèm';
  static const compactWaiting = 'Đã gửi báo cáo · Chờ CSKH';
  static const viewReport = 'Xem';
  static const reportTitle = 'Báo cáo sự cố';
  static const driverIncidentTitle = 'Báo sự cố đơn hàng';
  static const sendIncident = 'Gửi CSKH hỗ trợ';
  static const cargoMismatch = 'Hàng không đúng thông tin';
  static const cargoMismatchHint =
      'Sai kích thước, trọng lượng hoặc loại hàng đã khai báo.';
  static const pickupUnavailable = 'Không thể nhận hàng';
  static const pickupUnavailableHint =
      'Người gửi vắng mặt, chưa có hàng hoặc địa chỉ lấy sai.';
  static const deliveryUnavailable = 'Không thể giao hàng';
  static const deliveryUnavailableHint =
      'Người nhận không phản hồi, từ chối nhận hoặc địa chỉ sai.';
  static const otherIncident = 'Sự cố khác';
  static const otherIncidentHint = 'Xe hỏng hoặc vấn đề cần CSKH hỗ trợ.';
  static const cargoRequestHint =
      'Yêu cầu CSKH hủy nhận đơn. Chờ xác minh trước khi nhận hàng.';
  static const cargoPhotoRequired =
      'Thêm ít nhất một ảnh thể hiện hàng sai thông tin.';
  static const cargoAfterPickup =
      'Bạn đã nhận hàng và không thể yêu cầu hủy vì hàng sai thông tin.';
  static const pickupResponsibility =
      'Kiểm tra loại hàng, kích thước và trọng lượng. Sau khi xác nhận nhận hàng, bạn không thể yêu cầu hủy vì hàng sai thông tin.';
  static const incidentPending = 'Đang chờ CSKH xử lý';
  static const incidentPendingHint =
      'Yêu cầu hủy vì hàng sai thông tin. Chưa thể xác nhận nhận hàng.';
  static const viewConversation = 'Xem trao đổi';
  static const reasonUnavailable =
      'Loại sự cố không phù hợp với giai đoạn hiện tại.';
  static const cargoDescriptionHint =
      'Hàng thực tế khác khai báo thế nào? Ghi rõ kích thước hoặc trọng lượng.';
  static const recipientReturnTitle = 'Yêu cầu hoàn hàng';
  static const sendReport = 'Gửi cho CSKH';
  static const sendRecipientReturn = 'Gửi yêu cầu hoàn';
  static const recipientReturnReview = 'Xác nhận yêu cầu';
  static const recipientReturnHint =
      'Gửi báo cáo kèm yêu cầu hoàn. Chờ CSKH xác minh và duyệt.';
  static const recipientReturnSent =
      'Đã gửi báo cáo và yêu cầu hoàn. Chờ CSKH duyệt.';
  static const otherReasons = 'Thanh toán / khác';
  static const hideOtherReasons = 'Thu gọn';
  static const closeAction = 'Đóng';
  static const attached = 'Đã đính kèm';
  static const callEvidenceHint =
      'Ảnh rõ số người nhận và ≥3 cuộc gọi trong 10 phút chờ.';
  static const reviewHint = 'CSKH sẽ xác minh và hướng dẫn xử lý.';
  static const locationRequired = 'Cần vị trí hiện tại để gửi báo cáo.';
  static const locationRequiredShort = 'Bắt buộc';
  static const locationResolving = 'Đang xác định địa chỉ…';
  static const locationShared = 'Đã có vị trí';
  static const locationAddressUnavailable =
      'Đã có GPS; chưa xác định được địa chỉ.';
  static const locationPermissionDenied = 'Cho phép vị trí để gửi báo cáo.';
  static const locationUnavailable =
      'Chưa lấy được vị trí. Bật GPS và thử lại.';
  static const locationSummaryLabel = 'Vị trí';
  static const pickupWaitTitle = 'Thời gian chờ tại điểm lấy';
  static const deliveryWaitTitle = 'Thời gian chờ tại điểm giao';
  static const waitLoading = 'Đang kiểm tra thời gian chờ…';
  static const waitSyncing = 'Đang đồng bộ…';
  static const waitRetry = 'Thử lại';
  static const waitReadyBadge = 'Có thể báo cáo';
  static const pickupWaitHint =
      'Cần chờ đủ 10 phút từ khi xác nhận đã đến điểm lấy để được báo cáo.';
  static const deliveryWaitHint =
      'Cần chờ đủ 10 phút từ khi xác nhận đã đến điểm giao để được báo cáo.';
  static const waitReadyHint =
      'Đã đủ 10 phút chờ. Bạn có thể gửi báo cáo cho CSKH.';
  static String waitProgress(String elapsed) => 'Đã chờ $elapsed / 10:00';
  static String waitRemaining(String remaining) => 'Còn $remaining';
}
