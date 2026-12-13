import '../../core/mobile_app_role.dart';

abstract final class AssistantStrings {
  static const title = 'Trợ lý AI GiaoHang';
  static const orderChatTitle = 'Trợ lý AI';
  static const subtitle = 'Tra cứu nhanh đơn hàng, ví và chính sách';
  static const entryTitle = 'Trợ lý AI tra cứu nhanh';
  static const entryHint =
      'Hỏi trạng thái đơn, số dư ví, khóa nhận đơn, điểm vi phạm hoặc chính sách.';
  static const entryAction = 'Hỏi Trợ lý AI';

  static const welcomeCustomer =
      'Xin chào! Mình có thể giúp bạn tra cứu trạng thái đơn hàng, số dư ví và hướng dẫn giao nhận.';
  static const welcomeDriver =
      'Xin chào tài xế! Mình có thể tra cứu đơn đang giao, ví & thu nhập, lý do khóa nhận đơn, điểm vi phạm 14 ngày và hồ sơ KYC.';

  static const inputHint = 'Nhập câu hỏi của bạn...';
  static const sendTooltip = 'Gửi câu hỏi';
  static const thinking = 'Đang tra cứu dữ liệu...';
  static const unavailable =
      'Trợ lý chưa thể kết nối lúc này. Bạn có thể thử lại hoặc chuyển sang CSKH.';
  static const retry = 'Thử lại';
  static const handoffButton = 'Chuyển CSKH';
  static const handoffTooltip = 'Tạo yêu cầu hỗ trợ gửi CSKH kèm tóm tắt';
  static const handoffSuccess =
      'Đã tạo yêu cầu CSKH kèm tóm tắt hội thoại. Đang mở khung chat...';
  static const handoffFallback =
      'Đang mở khung chat CSKH với nội dung tóm tắt...';
  static const openTracking = 'Theo dõi đơn';

  static const orderSupportPrompt = 'Hỗ trợ đơn hàng';
  static const orderSupportPick = 'Chọn đơn cần hỗ trợ';
  static const orderSupportIntro =
      'Bạn gặp vấn đề gì với đơn này? Chọn một lý do bên dưới hoặc tự mô tả.';
  static const currentOrderWelcome =
      'Bạn cần kiểm tra thông tin hay hỏi cách xử lý cho đơn này?';
  static const currentOrderHandoffHint =
      'Bạn có thể chuyển sang CSKH bất cứ lúc nào.';
  static const currentOrderPrompts = [
    'Kiểm tra trạng thái đơn',
    'Sai hoặc thiếu địa chỉ',
    'Vấn đề thanh toán / COD',
  ];
  static const orderSupportEmpty =
      'Bạn chưa có đơn nào đang xử lý để hỗ trợ. Bạn vẫn có thể hỏi câu khác hoặc bấm Chuyển CSKH.';
  static const orderSupportLoadFailed =
      'Chưa tải được danh sách đơn. Bạn vui lòng thử lại.';
  static const orderSupportChange = 'Đổi đơn';

  static const disclaimer =
      'Trợ lý chỉ tra cứu và hướng dẫn. Mọi quyết định hoàn tiền, miễn vi phạm hoặc mở khóa đều do CSKH xử lý.';

  static List<String> quickPromptsFor(MobileAppRole role) =>
      role == MobileAppRole.driver ? driverPrompts : customerPrompts;

  static const customerPrompts = [
    'Đơn của tôi đang ở đâu?',
    'Kiểm tra số dư ví của tôi',
    'Hủy đơn trả trước hoàn tiền ở đâu?',
    'Phí giao hàng và COD tính thế nào?',
    orderSupportPrompt,
  ];

  static const driverPrompts = [
    'Vì sao tôi bị khóa nhận đơn?',
    'Điểm vi phạm của tôi còn bao lâu hết hạn?',
    'Kiểm tra ví và thu nhập hôm nay',
    'Hồ sơ KYC của tôi đang ở trạng thái nào?',
    'Đơn đang giao của tôi',
    orderSupportPrompt,
  ];
}
