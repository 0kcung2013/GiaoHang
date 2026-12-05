import 'package:flutter/material.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../../support_transactions/utils/transaction_ui.dart';
import '../../models/admin_section.dart';
import '../../models/admin_snapshot.dart';
import '../../models/admin_twin_snapshot.dart';
import '../../utils/admin_formatters.dart';

/// 6 phân hệ vận hành trên sân khấu Digital Twin; mỗi phân hệ mở một màn Admin.
enum AdminTwinNode {
  orders('ORDERS', 'Đơn hàng', Icons.inventory_2_rounded, AdminSection.orders),
  fleet('FLEET', 'Đội tài xế', Icons.two_wheeler_rounded, AdminSection.drivers),
  customers(
    'CUSTOMERS',
    'Khách hàng',
    Icons.people_alt_rounded,
    AdminSection.accounts,
  ),
  finance(
    'FINANCE',
    'Dòng tiền',
    Icons.account_balance_wallet_rounded,
    AdminSection.transactions,
  ),
  cases(
    'CASES',
    'Hỗ trợ & sự cố',
    Icons.radar_rounded,
    AdminSection.monitoring,
  ),
  reviews('QUALITY', 'Chất lượng', Icons.star_rounded, AdminSection.reviews);

  const AdminTwinNode(this.code, this.title, this.icon, this.section);
  final String code, title;
  final IconData icon;
  final AdminSection section;

  Key get key => Key('admin-twin-node-$name');

  Color get color => switch (this) {
    orders => ReviewHudColors.cyan,
    fleet => ReviewHudColors.amber,
    customers => ReviewHudColors.blue,
    finance => ReviewHudColors.emerald,
    cases => ReviewHudColors.violet,
    reviews => const Color(0xFFFF6B9A),
  };

  bool get onLeft => this == orders || this == fleet || this == customers;

  int get row => switch (this) {
    orders || finance => 0,
    fleet || cases => 1,
    customers || reviews => 2,
  };
}

typedef AdminTwinFact = ({String label, String value});

/// Chỉ số sống của một phân hệ, tính từ dữ liệu thật; không có dữ liệu thì "—".
class AdminTwinVitals {
  const AdminTwinVitals({
    required this.primary,
    required this.primaryLabel,
    required this.facts,
    this.alertLevel = 0,
    this.alertText,
  });

  final String primary, primaryLabel;
  final List<AdminTwinFact> facts;

  /// 0 ổn định, 1 cần chú ý, 2 khẩn.
  final int alertLevel;
  final String? alertText;

  Color colorFor(AdminTwinNode node) => switch (alertLevel) {
    2 => ReviewHudColors.red,
    1 => ReviewHudColors.amber,
    _ => node.color,
  };

  static String _n(int? value) => formatAdminCount(value);
  static int? _sum(int? a, int? b) =>
      a == null && b == null ? null : (a ?? 0) + (b ?? 0);

  factory AdminTwinVitals.of(
    AdminTwinNode node,
    AdminTwinSnapshot twin,
    AdminSnapshot? admin,
  ) {
    switch (node) {
      case AdminTwinNode.orders:
        final overdue = twin.activeOverdueOrders ?? 0;
        final late = twin.lateOrders ?? 0;
        return AdminTwinVitals(
          primary: _n(twin.totalOrders),
          primaryLabel: 'Tổng đơn',
          facts: [
            (label: 'Đang giao', value: _n(twin.inProgress)),
            (label: 'Chờ nhận', value: _n(twin.waitingPickup)),
            (label: 'Trễ hạn', value: _n(twin.lateOrders)),
          ],
          alertLevel: overdue > 0 ? 2 : (late > 0 ? 1 : 0),
          alertText: late > 0 ? '$late đơn trễ hạn' : null,
        );
      case AdminTwinNode.fleet:
        final kyc = admin?[AdminMetric.kyc] ?? 0;
        return AdminTwinVitals(
          primary: _n(twin.onlineDrivers),
          primaryLabel: 'Đang online',
          facts: [
            (label: 'Đã duyệt', value: _n(twin.approvedDrivers)),
            (label: 'Sẵn sàng', value: _n(twin.readyDrivers)),
            (label: 'KYC chờ', value: _n(admin?[AdminMetric.kyc])),
          ],
          alertLevel: kyc > 0 ? 1 : 0,
          alertText: kyc > 0 ? '$kyc hồ sơ KYC chờ duyệt' : null,
        );
      case AdminTwinNode.customers:
        final disabled = admin?[AdminMetric.disabledAccounts] ?? 0;
        return AdminTwinVitals(
          primary: _n(admin?[AdminMetric.customers]),
          primaryLabel: 'Khách hàng',
          facts: [
            (label: 'Doanh nghiệp', value: _n(twin.businessCustomers)),
            (label: 'Bị khóa', value: _n(admin?[AdminMetric.disabledAccounts])),
            (label: 'CSKH', value: _n(twin.supportStaff)),
          ],
          alertLevel: disabled > 0 ? 1 : 0,
          alertText: disabled > 0 ? '$disabled tài khoản bị khóa' : null,
        );
      case AdminTwinNode.finance:
        return AdminTwinVitals(
          primary: twin.revenue == null
              ? '—'
              : TransactionUi.money(twin.revenue!),
          primaryLabel: 'Doanh thu đã giao',
          facts: [
            (label: 'Đã giao', value: _n(twin.deliveredCount)),
            (
              label: 'Thành công',
              value: twin.successRatePct == null
                  ? '—'
                  : '${twin.successRatePct!.toStringAsFixed(0)}%',
            ),
            (label: 'Hủy/hoàn', value: _n(twin.cancelledReturned)),
          ],
        );
      case AdminTwinNode.cases:
        final overdue = twin.liveOverdueHumanTickets ?? 0;
        final critical = twin.riskCases?.criticalActive ?? 0;
        return AdminTwinVitals(
          primary: _n(twin.liveOpenHumanTickets),
          primaryLabel: 'Hồ sơ đang mở',
          facts: [
            (label: 'Quá SLA', value: _n(twin.liveOverdueHumanTickets)),
            (label: 'Sự cố mở', value: _n(twin.riskCases?.active)),
            (
              label: 'Chờ Admin',
              value: _n(
                _sum(
                  twin.supportCases?.waitingAdmin,
                  twin.riskCases?.waitingAdmin,
                ),
              ),
            ),
          ],
          alertLevel: (overdue > 0 || critical > 0) ? 2 : 0,
          alertText: overdue > 0
              ? '$overdue hồ sơ quá hạn SLA'
              : (critical > 0 ? '$critical sự cố nghiêm trọng' : null),
        );
      case AdminTwinNode.reviews:
        final pending = twin.pendingReviewCases ?? 0;
        return AdminTwinVitals(
          primary: twin.avgRating == null
              ? '—'
              : twin.avgRating!.toStringAsFixed(2),
          primaryLabel: 'Điểm trung bình',
          facts: [
            (label: 'Đánh giá', value: _n(twin.totalReviews)),
            (label: 'Điểm 1–3', value: _n(twin.lowRatingReviews)),
            (label: 'Hồ sơ chờ', value: _n(twin.pendingReviewCases)),
          ],
          alertLevel: pending > 0 ? 1 : 0,
          alertText: pending > 0 ? '$pending hồ sơ đánh giá chờ xử lý' : null,
        );
    }
  }
}
