import 'package:giaohang_domain/giaohang_domain.dart';

/// Actual delivery payments and refunds in the selected transaction dates.
class ReportCashFlow {
  ReportCashFlow(Iterable<BusinessReportMovement> movements)
    : entries = List.unmodifiable(
        movements.where((movement) => _paymentKinds.contains(movement.kind)),
      ) {
    for (final movement in entries) {
      switch (movement.kind) {
        case 'delivery_fee_payment' || 'vnpay_payment':
          _paid -= movement.amount;
        case 'delivery_fee_refund':
          _refunded += movement.amount;
      }
    }
  }

  static const _paymentKinds = {
    'delivery_fee_payment',
    'vnpay_payment',
    'delivery_fee_refund',
  };

  final List<BusinessReportMovement> entries;
  int _paid = 0;
  int _refunded = 0;

  int get paid => _paid;
  int get refunded => _refunded;
  int get netPaid => paid - refunded;
  bool get hasPayments => entries.isNotEmpty;
}
