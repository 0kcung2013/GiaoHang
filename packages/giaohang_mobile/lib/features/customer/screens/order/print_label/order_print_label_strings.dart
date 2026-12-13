abstract final class OrderPrintLabelStrings {
  static const actionTitle = 'Nhãn dán kiện hàng';
  static const actionDescription = 'Xem trước và in phiếu gửi khổ A6';
  static const screenTitle = 'In phiếu gửi';
  static const lanNotice =
      'Mở ứng dụng bằng địa chỉ Wi-Fi của máy tính để thêm mã QR vào phiếu.';
  static const nativeNotice = 'Mở GiaoHang trên trình duyệt để in phiếu gửi.';
  static const previewSemantics = 'Bản xem trước nhãn dán kiện hàng';
  static const printSettings = 'Thiết lập in';
  static const paperSize = 'Khổ giấy';
  static const paperSizeValue = 'A6 · 105 × 148 mm';
  static const copies = 'Số bản';
  static const decreaseCopies = 'Giảm số bản in';
  static const increaseCopies = 'Tăng số bản in';
  static const printAction = 'In phiếu gửi';
  static const printingAction = 'Đang chuẩn bị nhãn...';
  static const printFailed = 'Chưa mở được hộp thoại in. Vui lòng thử lại.';
  static const scanCaption = 'Quét để xem đơn hàng';
  static const close = 'Đóng';

  static const brand = 'GIAOHANG';
  static const labelTitle = 'PHIẾU GỬI HÀNG';
  static const recipient = 'NGƯỜI NHẬN';
  static const deliveryAddress = 'ĐỊA CHỈ GIAO';
  static const pickupAddress = 'ĐIỂM LẤY HÀNG';
  static const cargo = 'KIỆN HÀNG';
  static const note = 'LƯU Ý';
  static const weight = 'KHỐI LƯỢNG';
  static const handling = 'ĐẶC TÍNH';
  static const fragileFlag = 'Hàng dễ vỡ';
  static const expressFlag = 'Giao hỏa tốc';
  static const standardFlag = 'Hàng tiêu chuẩn';
  static const signatureTitle = 'CHỮ KÝ NGƯỜI NHẬN';
  static const signatureHint = 'Xác nhận hàng nguyên vẹn';
  static const noData = 'Chưa cập nhật';
  static const noCollection = 'KHÔNG THU HỘ';
  static const collectOnDelivery = 'THU HỘ';
  static const standardService = 'TIÊU CHUẨN';
  static const expressService = 'HỎA TỐC';
  static const fragileService = 'DỄ VỠ';
  static const documentService = 'TÀI LIỆU';

  static String serviceLabel(String value) => switch (value) {
    'express' => expressService,
    'fragile' => fragileService,
    'document' => documentService,
    _ => standardService,
  };
}
