import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_sections.dart';

class BusinessOrderSample {
  const BusinessOrderSample({
    required this.createdAt,
    required this.status,
    this.creatorId,
  });
  final DateTime createdAt;
  final String status;
  final String? creatorId;

  BusinessOrderPhase get phase => BusinessOrderPhase.values.firstWhere(
    (phase) => phase.codes.contains(status),
    orElse: () => BusinessOrderPhase.other,
  );
}

class BusinessFinanceSnapshot {
  BusinessFinanceSnapshot(Iterable<BusinessReportOrder> orders)
    : orders = List.unmodifiable(orders);
  final List<BusinessReportOrder> orders;
  int get cost => orders.fold(0, (sum, order) => sum + order.senderCharge);
  int get cod => orders.fold(
    0,
    (sum, order) => sum + (order.status == 'delivered' ? order.cod : 0),
  );
  int get returnCost => orders.fold(
    0,
    (sum, order) => sum + (order.status == 'returned' ? order.senderCharge : 0),
  );
}

typedef BusinessTimeBucket = ({String label, DateTime start, DateTime end});

List<BusinessTimeBucket> businessTimeBuckets(DateTimeRange range) {
  final start = DateTime.utc(
    range.start.year,
    range.start.month,
    range.start.day,
  );
  final end = DateTime.utc(range.end.year, range.end.month, range.end.day + 1);
  final days = end.difference(start).inDays;
  if (days == 1) {
    return [
      for (var hour = 0; hour < 24; hour += 4)
        (
          label: '${hour.toString().padLeft(2, '0')}h',
          start: start
              .add(Duration(hours: hour))
              .subtract(VietnamTime.utcOffset),
          end: start
              .add(Duration(hours: hour + 4))
              .subtract(VietnamTime.utcOffset),
        ),
    ];
  }
  final step = (days / 8).ceil();
  return [
    for (var offset = 0; offset < days; offset += step)
      _bucket(start, offset, offset + step < days ? offset + step : days),
  ];
}

BusinessTimeBucket _bucket(DateTime start, int offset, int end) {
  final first = start.add(Duration(days: offset));
  return (
    label: '${first.day}/${first.month}',
    start: first.subtract(VietnamTime.utcOffset),
    end: start.add(Duration(days: end)).subtract(VietnamTime.utcOffset),
  );
}

bool inBusinessBucket(DateTime date, BusinessTimeBucket bucket) =>
    !date.isBefore(bucket.start) && date.isBefore(bucket.end);

DateTimeRange businessPreviousRange(DateTimeRange current) {
  final first = DateTime.utc(
    current.start.year,
    current.start.month,
    current.start.day,
  );
  final last = DateTime.utc(
    current.end.year,
    current.end.month,
    current.end.day,
  );
  final days = last.difference(first).inDays + 1;
  final start = first.subtract(Duration(days: days));
  final end = first.subtract(const Duration(days: 1));
  return DateTimeRange(
    start: DateTime(start.year, start.month, start.day),
    end: DateTime(end.year, end.month, end.day),
  );
}
