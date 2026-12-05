import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_twin_snapshot.dart';

enum AdminTwinSignal { connected, disconnected, operations, system }

/// Nguồn dữ liệu Digital Twin của Admin (chỉ đọc).
abstract interface class AdminTwinRepository {
  /// [range] là một trong `today`, `7d`, `30d`, `all`.
  Future<AdminTwinSnapshot> fetch(String range);

  /// Trạng thái kênh và các thay đổi cần tải lại bản chụp.
  Stream<AdminTwinSignal> changes();
}

class SupabaseAdminTwinRepository implements AdminTwinRepository {
  SupabaseAdminTwinRepository(this.client);
  final SupabaseClient client;
  static const timeout = Duration(seconds: 20);
  static const realtimeTables = [
    'orders',
    'support_tickets',
    'risk_reports',
    'drivers',
    'driver_profile_change_requests',
  ];

  @override
  Future<AdminTwinSnapshot> fetch(String range) async {
    // Bản chụp vận hành là bắt buộc; hai nguồn bổ sung lỗi thì chỉ mất phần đó.
    final cases = _optional(() => client.rpc('case_management_dashboard'));
    final stats = _optional(() => client.rpc('admin_dashboard_stats'));
    final snapshot = await client
        .rpc('support_dashboard_snapshot', params: {'p_range': range})
        .timeout(timeout);
    if (snapshot is! Map) {
      throw const FormatException('Invalid admin twin snapshot');
    }
    return AdminTwinSnapshot.fromJson(
      Map<String, dynamic>.from(snapshot),
      cases: await cases,
      stats: await stats,
    );
  }

  Future<Map<String, dynamic>?> _optional(
    Future<dynamic> Function() call,
  ) async {
    try {
      final result = await call().timeout(timeout);
      return result is Map ? Map<String, dynamic>.from(result) : null;
    } on Exception {
      return null;
    }
  }

  @override
  Stream<AdminTwinSignal> changes() {
    RealtimeChannel? channel;
    late final StreamController<AdminTwinSignal> controller;
    controller = StreamController<AdminTwinSignal>(
      onListen: () {
        channel = client.channel(
          'admin-twin-${DateTime.now().millisecondsSinceEpoch}',
        );
        for (final table in realtimeTables) {
          channel!.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: (_) {
              if (!controller.isClosed) {
                controller.add(switch (table) {
                  'support_tickets' ||
                  'risk_reports' => AdminTwinSignal.operations,
                  _ => AdminTwinSignal.system,
                });
              }
            },
          );
        }
        channel!.subscribe((status, [error]) {
          if (controller.isClosed || channel == null) return;
          controller.add(
            status == RealtimeSubscribeStatus.subscribed
                ? AdminTwinSignal.connected
                : AdminTwinSignal.disconnected,
          );
        });
      },
      onCancel: () async {
        final active = channel;
        channel = null;
        if (active != null) await client.removeChannel(active);
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }
}
