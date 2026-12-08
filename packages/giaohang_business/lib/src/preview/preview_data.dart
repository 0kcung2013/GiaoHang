import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_sections.dart';

/// In-memory data shared by the campus and the department previews.
class PreviewData {
  PreviewData() {
    for (var ago = 0; ago < 66; ago++) {
      final seed = (today.difference(DateTime(2024)).inDays - ago).abs();
      final day = DateTime(today.year, today.month, today.day - ago);
      final volume = 18 + (seed * seed + ago * 11) % 19;
      for (var i = 0; i < volume; i++) {
        final result = (seed + i * 7) % 23;
        final status = result == 0
            ? BusinessOrderPhase.cancelled
            : result <= 2
            ? BusinessOrderPhase.returns
            : result <= 7 && ago < 3
            ? BusinessOrderPhase.open
            : BusinessOrderPhase.delivered;
        final creator = people[(i * 3 + seed + i ~/ 6) % people.length];
        final index = 10647 - ago * 45 - i;
        shipments.add(
          PreviewOrder(
            code: 'GH-$index',
            person: creator,
            phase: status,
            time: DateTime(
              day.year,
              day.month,
              day.day,
              17 - i ~/ 4,
              53 - i % 4 * 13,
            ),
            charge: 29000 + ((seed + i * 5) % 9) * 3500,
            parcelValue: i % 4 == 0
                ? 0
                : 125000 + ((seed + i * 17) % 17) * 35000,
          ),
        );
      }
    }
  }

  static const people = [
    'Minh Anh',
    'Quốc Huy',
    'Thảo Linh',
    'Bảo Ngọc',
    'Gia Hân',
    'Hoàng Nam',
    'Khánh Vy',
    'Tuấn Phong',
  ];
  static const pendingEmails = ['linh@example.com', 'huy@example.com'];
  final today = VietnamTime.dateOnly(VietnamTime.now());
  final shipments = <PreviewOrder>[];

  DateTimeRange range(BusinessPeriod period) => DateTimeRange(
    start: switch (period) {
      BusinessPeriod.today => today,
      BusinessPeriod.week => DateTime(today.year, today.month, today.day - 6),
      BusinessPeriod.month => DateTime(today.year, today.month),
    },
    end: today,
  );

  List<PreviewOrder> inRange(DateTimeRange range) {
    final end = DateTime(range.end.year, range.end.month, range.end.day + 1);
    return shipments
        .where(
          (order) =>
              !order.time.isBefore(range.start) && order.time.isBefore(end),
        )
        .toList();
  }

  static int cost(Iterable<PreviewOrder> orders) =>
      orders.fold(0, (total, order) => total + order.cost);
  static int cod(Iterable<PreviewOrder> orders) =>
      orders.fold(0, (total, order) => total + order.cod);
}

class PreviewOrder {
  const PreviewOrder({
    required this.code,
    required this.person,
    required this.phase,
    required this.time,
    required this.charge,
    required this.parcelValue,
  });

  final String code, person;
  final BusinessOrderPhase phase;
  final DateTime time;
  final int charge, parcelValue;
  int get cost =>
      phase == BusinessOrderPhase.delivered ||
          phase == BusinessOrderPhase.returns
      ? charge
      : 0;
  int get cod => phase == BusinessOrderPhase.delivered ? parcelValue : 0;
}

String previewDate(DateTime day) =>
    '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';

String previewTime(DateTime time) =>
    '${previewDate(time)}  ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
