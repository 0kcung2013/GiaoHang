enum PlatformFeeFilter { all, customer, driver, refund, outstanding }

class PlatformFeeReport {
  const PlatformFeeReport({
    required this.customerFee,
    required this.driverFee,
    required this.refunds,
    required this.outstanding,
    required this.filteredCount,
    required this.rows,
  });

  factory PlatformFeeReport.fromJson(Map<String, dynamic> json) =>
      PlatformFeeReport(
        customerFee: (json['customer_fee'] as num).toInt(),
        driverFee: (json['driver_fee'] as num).toInt(),
        refunds: (json['refunds'] as num).toInt(),
        outstanding: (json['outstanding'] as num).toInt(),
        filteredCount: (json['filtered_count'] as num).toInt(),
        rows: (json['rows'] as List<dynamic>)
            .map(
              (row) => PlatformFeeEvent.fromJson(row as Map<String, dynamic>),
            )
            .toList(growable: false),
      );

  static const pageSize = 20;
  final int customerFee;
  final int driverFee;
  final int refunds;
  final int outstanding;
  final int filteredCount;
  final List<PlatformFeeEvent> rows;

  int get netFee => customerFee + driverFee - refunds;
}

class PlatformFeeEvent {
  const PlatformFeeEvent({
    required this.id,
    required this.orderId,
    required this.trackingCode,
    required this.kind,
    required this.eventType,
    required this.source,
    required this.paymentMethod,
    required this.occurredAt,
    required this.amount,
    required this.outstanding,
  });

  factory PlatformFeeEvent.fromJson(Map<String, dynamic> json) =>
      PlatformFeeEvent(
        id: json['id'] as String,
        orderId: json['order_id'] as String,
        trackingCode: json['tracking_code'] as String?,
        kind: PlatformFeeFilter.values.byName(json['kind'] as String),
        eventType: json['event_type'] as String,
        source: json['source'] as String,
        paymentMethod: json['payment_method'] as String?,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
        amount: (json['amount'] as num).toInt(),
        outstanding: (json['outstanding'] as num).toInt(),
      );

  final String id;
  final String orderId;
  final String? trackingCode;
  final PlatformFeeFilter kind;
  final String eventType;
  final String source;
  final String? paymentMethod;
  final DateTime occurredAt;
  final int amount;
  final int outstanding;
}
