import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/platform_fee_report.dart';

typedef PlatformFeeReportLoader =
    Future<PlatformFeeReport> Function({
      required DateTime start,
      required DateTime end,
      required PlatformFeeFilter filter,
      required int offset,
    });

class PlatformFeeReportRepository {
  const PlatformFeeReportRepository(this._client);

  final SupabaseClient _client;

  Future<PlatformFeeReport> load({
    required DateTime start,
    required DateTime end,
    required PlatformFeeFilter filter,
    required int offset,
  }) async {
    final result = await _client.rpc<Map<String, dynamic>>(
      'admin_platform_fee_report',
      params: {
        'p_start': _calendarDate(start),
        'p_end': _calendarDate(end),
        'p_kind': filter.name,
        'p_offset': offset,
      },
    );
    return PlatformFeeReport.fromJson(result);
  }

  String _calendarDate(DateTime value) => DateTime.utc(
    value.year,
    value.month,
    value.day,
  ).toIso8601String().split('T').first;
}
