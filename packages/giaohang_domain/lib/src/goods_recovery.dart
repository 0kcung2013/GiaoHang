const goodsRecoveryCategories = {
  'damaged': 'Hư hỏng do bảo quản sai',
  'missing': 'Mất hoặc giao sai hàng',
  'appropriation': 'Cố ý chiếm giữ hàng',
};

const goodsRecoveryMeasures = {
  'reminder': 'Nhắc nhở',
  'warning': 'Cảnh cáo',
  'lock': 'Khóa nhận đơn mới',
};

String? goodsRecoveryAppealLabel(Object? state) => switch (state) {
  'pending' => 'Có kháng cáo',
  'withdrawn' => 'Đã rút kháng cáo',
  'upheld' => 'Giữ nguyên quyết định',
  'reduced' => 'Đã giảm mức xử lý',
  'revoked' => 'Đã hủy quyết định',
  _ => null,
};

int goodsRecoveryGross(int loss, String category) =>
    loss + (category == 'appropriation' ? (loss + 1) ~/ 2 : 0);
