import 'package:giaohang_domain/giaohang_domain.dart';

abstract final class SupportOrderProofStrings {
  static const title = 'Bằng chứng bàn giao';
  static const pickup = 'Ảnh lấy hàng';
  static const delivery = 'Ảnh giao hàng';
  static const returned = 'Ảnh hoàn hàng';
  static const notVisible = 'Chưa có ảnh được hiển thị';
  static const loadError = 'Không thể tải danh sách ảnh.';
  static const imageError = 'Không thể tải ảnh';
  static const loading = 'Đang tải ảnh';
  static const retry = 'Thử lại';
  static const refresh = 'Tải lại ảnh';
  static const view = 'Xem ảnh lớn';
  static const zoom = 'Cuộn hoặc chụm để phóng to ảnh';
  static const close = 'Đóng ảnh';

  static String stageLabel(String stage) => switch (stage) {
    'pickup' => pickup,
    'delivery' => delivery,
    'return' => returned,
    'return_signature' => 'Chữ ký người tiếp nhận hàng hoàn',
    _ when returnProofPhotoNumber(stage) != null =>
      '$returned ${returnProofPhotoNumber(stage)}',
    _ => switch ((
      pickupProofPhotoNumber(stage),
      deliveryProofPhotoNumber(stage),
    )) {
      (final int number, _) => '$pickup $number',
      (_, final int number) => '$delivery $number',
      _ => title,
    },
  };
}
