import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/models/notification_model.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'driver_goods_recovery_summary.dart';
import 'driver_violation_repository.dart';

enum DriverRecoveryNoticeAction { acknowledge, openCase }

class DriverGoodsRecoveryNoticeSheet extends StatefulWidget {
  const DriverGoodsRecoveryNoticeSheet({
    super.key,
    required this.notification,
    required this.loadCase,
  });

  final NotificationModel notification;
  final Future<ViolationRow?> Function(String) loadCase;

  @override
  State<DriverGoodsRecoveryNoticeSheet> createState() =>
      _DriverGoodsRecoveryNoticeSheetState();
}

class _DriverGoodsRecoveryNoticeSheetState
    extends State<DriverGoodsRecoveryNoticeSheet> {
  late final Future<ViolationRow?> _case = Future.sync(
    () => widget.loadCase(widget.notification.goodsRecoveryId!),
  ).timeout(const Duration(seconds: 8));

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.md,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: DriverColors.bgWarm,
                            borderRadius: DriverRadius.md,
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            color: DriverColors.accentInk,
                            size: 26,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppSpacing.xs,
                            children: [
                              Text(
                                'Thông báo truy thu',
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: DriverColors.textSecondary,
                                ),
                              ),
                              Text(
                                widget.notification.title,
                                style: AppTextStyles.headingMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    FutureBuilder<ViolationRow?>(
                      future: _case,
                      builder: (context, snapshot) {
                        final row = snapshot.data;
                        if (row == null || row['recovery'] is! Map) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.sm,
                            children: [
                              Text(
                                widget.notification.body,
                                style: AppTextStyles.bodyMedium,
                              ),
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting)
                                const LinearProgressIndicator(minHeight: 2),
                            ],
                          );
                        }
                        final recovery = row['recovery'] as Map;
                        final deadline = driverRecoveryTime(
                          recovery['appeal_deadline'],
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.md,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: AppSpacing.xs,
                              children: [
                                Text(
                                  'Đơn ${row['tracking_code'] ?? '—'}',
                                  style: AppTextStyles.labelLarge,
                                ),
                                if (row['reason'] case final String reason)
                                  Text(reason, style: AppTextStyles.bodyMedium),
                              ],
                            ),
                            DriverGoodsRecoveryBalance(row: row),
                            if (recovery['amount_refunded']
                                case final num refunded when refunded > 0)
                              Text(
                                'Đã hoàn vào ví ${formatVnd(refunded.toInt())}',
                                style: AppTextStyles.labelMedium,
                              ),
                            if (row['points'] case final int points
                                when row['active'] == true && points > 0)
                              Text(
                                '$points điểm còn hiệu lực',
                                style: AppTextStyles.labelMedium,
                              ),
                            if (row['can_appeal'] == true && deadline != null)
                              Text(
                                'Hạn kháng cáo $deadline (GMT+7)',
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: DriverColors.accentInk,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: DriverColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xs,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(
                      context,
                      DriverRecoveryNoticeAction.openCase,
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Xem hồ sơ truy thu'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: DriverColors.accent,
                      foregroundColor: DriverColors.textOnAccent,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(
                      context,
                      DriverRecoveryNoticeAction.acknowledge,
                    ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Text('Đã xem'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
