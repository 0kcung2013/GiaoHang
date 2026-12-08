import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

const businessHomePath = '/business';

bool isBusinessLocation(String path) =>
    path == businessHomePath || path.startsWith('$businessHomePath/');

enum BusinessSection {
  people('members', 'Phòng nhân sự', Icons.groups_outlined),
  orders('orders', 'Trung tâm đơn hàng', Icons.inventory_2_outlined),
  finance('finance', 'Phòng tài chính', Icons.account_balance_wallet_outlined),
  reports('reports', 'Báo cáo & Bảng kê', Icons.description_outlined);

  const BusinessSection(this.segment, this.label, this.icon);
  final String segment;
  final String label;
  final IconData icon;
  String get path => '$businessHomePath/$segment';

  String location(Map<String, String> filters) =>
      Uri(path: path, queryParameters: filters).toString();
}

enum BusinessPeriod {
  today('Hôm nay'),
  week('7 ngày gần nhất'),
  month('Tháng này');

  const BusinessPeriod(this.label);
  final String label;

  static BusinessPeriod parse(
    String? value, {
    required BusinessPeriod fallback,
  }) => values.asNameMap()[value] ?? fallback;

  DateTimeRange range([DateTime? clock]) {
    final today = VietnamTime.dateOnly(VietnamTime.now(clock: clock));
    final start = switch (this) {
      BusinessPeriod.today => today,
      BusinessPeriod.week => DateTime(today.year, today.month, today.day - 6),
      BusinessPeriod.month => DateTime(today.year, today.month),
    };
    return DateTimeRange(start: start, end: today);
  }
}

enum BusinessOrderPhase {
  open('Đang xử lý', [
    'pending',
    'confirmed',
    'assigned',
    'picking_up',
    'delivering',
    'risk_hold',
  ]),
  delivered('Đã giao', ['delivered']),
  returns('Hoàn hàng', ['return_approved', 'returning', 'returned']),
  cancelled('Đã hủy', ['cancelled']),
  other('Khác', []);

  const BusinessOrderPhase(this.label, this.codes);
  final String label;
  final List<String> codes;

  static final knownCodes = [for (final phase in values) ...phase.codes];
}

abstract final class BusinessText {
  static const title = 'Tổng quan doanh nghiệp';
  static const owner = 'Chủ doanh nghiệp';
  static const refresh = 'Làm mới';
  static const retry = 'Thử lại';
  static const unavailable = 'Không tải được dữ liệu.';
  static const empty = 'Chưa có dữ liệu trong kỳ này.';
  static const close = 'Đóng';
  static const serviceCost = 'Chi phí giao hàng';
  static const cod = 'COD thu hộ';
  static const activeMembers = 'Nhân viên hoạt động';
  static const pendingInvites = 'Lời mời đang chờ';
  static const transactions = 'Giao dịch ví';
  static const audit = 'Lịch sử đối chứng';
  static const allOrders = 'Tất cả đơn';
  static const needsAttention = 'Đơn cần xử lý';
  static const lateDelivery = 'Quá giờ giao dự kiến';
  static const pendingCod = 'Chờ ghi có';
  static const personalOrder = 'Đơn cá nhân';
}
