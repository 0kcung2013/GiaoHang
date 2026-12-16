class ReviewStrings {
  static const driverTitle = 'Đánh giá tài xế';
  static const reviewNow = 'Đánh giá ngay';
  static const customerTitle = 'Đánh giá khách hàng';
  static const driver = 'Tài xế giao hàng';
  static const customer = 'Khách hàng';
  static const chooseStars = 'Chạm để chọn số sao';
  static const ratingLabels = [
    chooseStars,
    'Rất không hài lòng',
    'Không hài lòng',
    'Bình thường',
    'Hài lòng',
    'Rất hài lòng',
  ];
  static const quickFeedback = 'Nhận xét nhanh';
  static const commentHint = 'Viết thêm nhận xét…';
  static const comment = 'Nhận xét';
  static const optional = 'Không bắt buộc';
  static const skip = 'Bỏ qua';
  static const submit = 'Gửi đánh giá';
  static const submitting = 'Đang gửi đánh giá';
  static const success = 'Cảm ơn bạn đã đánh giá!';
  static const alreadyRecorded = 'Đánh giá của bạn đã được ghi nhận.';
  static const retry = 'Thử lại';
  static String stars(int value) => '$value sao';
}
