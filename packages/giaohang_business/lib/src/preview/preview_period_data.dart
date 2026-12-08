import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../business_sections.dart';
import 'preview_data.dart';

class PreviewBucket {
  const PreviewBucket(this.label, this.rows, this.previous);
  final String label;
  final List<PreviewOrder> rows, previous;
}

List<PreviewBucket> previewBuckets(
  PreviewData data,
  DateTimeRange range,
  BusinessPeriod period,
) {
  final days =
      DateTime.utc(range.end.year, range.end.month, range.end.day)
          .difference(
            DateTime.utc(range.start.year, range.start.month, range.start.day),
          )
          .inDays +
      1;
  if (period == BusinessPeriod.today) {
    final today = data.inRange(range);
    final day = DateTime(
      range.start.year,
      range.start.month,
      range.start.day - 1,
    );
    final yesterday = data.inRange(DateTimeRange(start: day, end: day));
    return [
      for (var hour = 0; hour < 24; hour += 4)
        PreviewBucket(
          '${hour.toString().padLeft(2, '0')}h',
          today
              .where((row) => row.time.hour >= hour && row.time.hour < hour + 4)
              .toList(),
          yesterday
              .where((row) => row.time.hour >= hour && row.time.hour < hour + 4)
              .toList(),
        ),
    ];
  }
  // Keep the chart scannable on the month view by grouping up to four days.
  final step = (days / 8).ceil();
  final buckets = <PreviewBucket>[];
  DateTime day(int offset) =>
      DateTime(range.start.year, range.start.month, range.start.day + offset);
  for (var start = 0; start < days; start += step) {
    final end = math.min(days - 1, start + step - 1);
    buckets.add(
      PreviewBucket(
        previewDate(day(start)),
        data.inRange(DateTimeRange(start: day(start), end: day(end))),
        data.inRange(
          DateTimeRange(start: day(start - days), end: day(end - days)),
        ),
      ),
    );
  }
  return buckets;
}
