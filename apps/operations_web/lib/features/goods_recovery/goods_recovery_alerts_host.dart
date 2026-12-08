import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'goods_recovery_dialog.dart';
import 'goods_recovery_repository.dart';

class GoodsRecoveryAlertsHost extends StatefulWidget {
  const GoodsRecoveryAlertsHost({super.key, required this.child});
  final Widget child;

  @override
  State<GoodsRecoveryAlertsHost> createState() =>
      _GoodsRecoveryAlertsHostState();
}

class _GoodsRecoveryAlertsHostState extends State<GoodsRecoveryAlertsHost> {
  late final _repository = GoodsRecoveryRepository(Supabase.instance.client);
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    final user = _repository.userId;
    if (user == null) return;
    _channel = _repository.client
        .channel('goods-recovery-alerts:$user:${identityHashCode(this)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user,
          ),
          callback: (event) {
            final row = event.newRecord;
            if (!mounted ||
                _repository.userId != user ||
                row['goods_recovery_id'] == null) {
              return;
            }
            final order = row['order_id'] as String?;
            final title = row['title'] as String?;
            if (order == null || title == null) return;
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(
                content: Text(title),
                action: SnackBarAction(
                  label: 'Xem hồ sơ',
                  onPressed: () {
                    if (mounted && _repository.userId == user) {
                      unawaited(showGoodsRecovery(context, _repository, order));
                    }
                  },
                ),
              ),
            );
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    if (_channel case final channel?) {
      unawaited(_repository.client.removeChannel(channel));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
