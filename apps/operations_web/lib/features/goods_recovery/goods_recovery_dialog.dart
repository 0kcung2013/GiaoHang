import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support_orders/data/support_order_repository.dart';
import '../support_orders/widgets/support_order_information_components.dart';
import '../support_orders/widgets/support_order_proofs.dart';
import '../support_reviews/twin/review_hud_theme.dart';
import 'goods_recovery_case_panel.dart';
import 'goods_recovery_form.dart';
import 'goods_recovery_repository.dart';
import 'goods_recovery_strings.dart';

Future<void> showGoodsRecovery(
  BuildContext context,
  GoodsRecoveryRepository repository,
  String order,
) => showDialog<void>(
  context: context,
  builder: (_) => _GoodsRecoveryDialog(order: order, repository: repository),
);

class _GoodsRecoveryDialog extends StatefulWidget {
  const _GoodsRecoveryDialog({required this.order, required this.repository});
  final String order;
  final GoodsRecoveryRepository repository;

  @override
  State<_GoodsRecoveryDialog> createState() => _GoodsRecoveryDialogState();
}

class _GoodsRecoveryDialogState extends State<_GoodsRecoveryDialog> {
  late final _proofRepository = SupabaseSupportOrderRepository(
    widget.repository.client,
  );
  late final RealtimeChannel _channel;
  RecoveryRow? _data;
  bool _editing = false;
  bool _busy = false;
  int _request = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _channel = widget.repository.watch(
      'order:${identityHashCode(this)}',
      () => unawaited(_load()),
      order: widget.order,
    );
  }

  @override
  void dispose() {
    unawaited(widget.repository.client.removeChannel(_channel));
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final data = await widget.repository.load(widget.order);
      if (!mounted || request != _request) return;
      setState(() => _data = data);
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Không tải được hồ sơ. Vui lòng thử lại.');
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      setState(() => _editing = false);
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = recoveryError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lineColor = isDark
        ? ReviewHudColors.borderSubtle
        : theme.colorScheme.outlineVariant;
    final data = _data;
    final item = data?['case'] as RecoveryRow?;
    final custodians = data?['custodians'] as List? ?? const [];
    final canEdit =
        item != null &&
        item['approved_at'] == null &&
        (item['driver_ticket_id'] == null ||
            custodians.any((driver) => driver['id'] == item['driver_id'])) &&
        (data!['admin'] == true || item['created_by'] == data['actor']);
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      backgroundColor: isDark ? ReviewHudColors.surfaceStrong : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? ReviewHudColors.border : Colors.transparent,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120, maxHeight: 840),
        child: Column(
          children: [
            if (isDark)
              Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ReviewHudColors.cyan.withValues(alpha: 0.8),
                      ReviewHudColors.cyan.withValues(alpha: 0.15),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDark
                          ? ReviewHudColors.cyan.withValues(alpha: 0.14)
                          : theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? ReviewHudColors.cyan.withValues(alpha: 0.4)
                            : Colors.transparent,
                      ),
                    ),
                    child: Icon(
                      Icons.fact_check_outlined,
                      size: 20,
                      color: isDark
                          ? ReviewHudColors.cyan
                          : theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          GoodsRecoveryStrings.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDark ? ReviewHudColors.text : null,
                          ),
                        ),
                        if (data != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Đơn ${data['tracking_code']}',
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? ReviewHudColors.cyan
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tải lại hồ sơ',
                    onPressed: _busy
                        ? null
                        : () {
                            setState(() => _error = null);
                            unawaited(_load());
                          },
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            if (_busy)
              const LinearProgressIndicator()
            else
              Divider(height: 1, color: lineColor),
            if (_error case final String error)
              Semantics(
                liveRegion: true,
                child: Container(
                  width: double.infinity,
                  color: theme.colorScheme.errorContainer,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    error,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ),
            Expanded(
              child: data == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator()
                          : OutlinedButton(
                              onPressed: () {
                                setState(() => _error = null);
                                unawaited(_load());
                              },
                              child: const Text('Thử lại'),
                            ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final evidence = _RecoveryEvidence(
                          data: data,
                          order: widget.order,
                          repository: _proofRepository,
                        );
                        final decision = item != null && (!_editing || !canEdit)
                            ? GoodsRecoveryCasePanel(
                                data: data,
                                edit: canEdit
                                    ? () => setState(() => _editing = true)
                                    : null,
                                busy: _busy,
                                change: (action, values) => _run(
                                  () => widget.repository.change(
                                    item,
                                    action,
                                    values,
                                  ),
                                ),
                              )
                            : custodians.isEmpty
                            ? const Text(
                                'Chưa có tài xế được xác nhận đã nhận hàng. Kiểm tra lịch sử đơn và ảnh lấy hàng.',
                              )
                            : GoodsRecoveryForm(
                                key: ValueKey(item?['version']),
                                repository: widget.repository,
                                order: widget.order,
                                data: data,
                                saving: _busy,
                                onSave: (values) =>
                                    _run(() => widget.repository.save(values)),
                              );
                        if (constraints.maxWidth < 760 ||
                            MediaQuery.textScalerOf(context).scale(1) > 1.35) {
                          return ListView(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            children: [
                              decision,
                              const SizedBox(height: AppSpacing.xl),
                              evidence,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: ListView(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                children: [evidence],
                              ),
                            ),
                            VerticalDivider(width: 1, color: lineColor),
                            Expanded(
                              flex: 6,
                              child: ListView(
                                padding: const EdgeInsets.all(AppSpacing.xl),
                                children: [decision],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecoveryEvidence extends StatelessWidget {
  const _RecoveryEvidence({
    required this.data,
    required this.order,
    required this.repository,
  });
  final RecoveryRow data;
  final String order;
  final SupportOrderRepository repository;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final item = data['case'] as RecoveryRow?;
    final events = List<RecoveryRow>.from(data['events'] as List);
    final value = data['goods_value'] as int;
    final secondaryColor = isDark
        ? ReviewHudColors.textSecondary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    final primaryColor = isDark
        ? ReviewHudColors.text
        : Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        SupportOrderInfoSection(
          title: 'Đối chiếu đơn hàng',
          icon: Icons.inventory_2_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Text(
                value > 0
                    ? 'Giá trị hàng khai báo · ${formatVnd(value)}'
                    : 'Đơn chưa khai báo giá trị hàng. Dùng chứng từ đã đối chiếu.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: value > 0 ? primaryColor : secondaryColor,
                  fontWeight: value > 0 ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: isDark ? ReviewHudColors.cyan : secondaryColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Nhận hàng · ${recoveryDate(data['pickup_at'])} (GMT+7)',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SupportOrderProofs(
          orderId: order,
          repository: repository,
          includeReturnEvidence: true,
          highlightedProofIds: Set<String>.from(
            item?['appeal_proofs'] as List? ?? [],
          ),
        ),
        if (events.isNotEmpty)
          SupportOrderInfoSection(
            title: 'Lịch sử xử lý',
            icon: Icons.history_rounded,
            collapsible: true,
            child: Column(
              children: [
                for (final event in events)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      switch (event['action']) {
                        'proposed' => 'Lưu đề xuất',
                        'approve' => 'Duyệt truy thu',
                        'contact' => 'Yêu cầu giải trình',
                        'collect' => 'Thu thêm từ ví',
                        'appeal' => 'Gửi kháng cáo',
                        'appeal_review' => 'CSKH gửi đề xuất kháng cáo',
                        'withdraw' => 'Rút kháng cáo',
                        'upheld' => 'Giữ nguyên quyết định',
                        'reduced' => 'Giảm mức xử lý',
                        'revoked' => 'Hủy quyết định',
                        _ => 'Cập nhật hồ sơ',
                      },
                      style: AppTextStyles.labelMedium.copyWith(
                        color: primaryColor,
                      ),
                    ),
                    subtitle: Text(
                      '${event['actor_name'] ?? '—'} · ${recoveryDate(event['created_at'])}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
