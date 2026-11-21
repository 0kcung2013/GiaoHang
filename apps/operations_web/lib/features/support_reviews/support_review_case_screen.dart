import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/widgets/support_workspace_scaffold.dart';
import '../support_orders/data/support_order_repository.dart';
import '../support_orders/dialogs/support_order_detail_dialog.dart';
import '../support_orders/widgets/support_order_proofs.dart';
import 'review_case_panels.dart';
import 'review_decision_dialog.dart';
import 'support_review_labels.dart';
import 'support_review_repository.dart';

class SupportReviewCaseScreen extends StatefulWidget {
  const SupportReviewCaseScreen({
    required this.id,
    this.admin = false,
    super.key,
  });
  final String id;
  final bool admin;

  @override
  State<SupportReviewCaseScreen> createState() =>
      _SupportReviewCaseScreenState();
}

class _SupportReviewCaseScreenState extends State<SupportReviewCaseScreen> {
  late final _client = Supabase.instance.client;
  late final _repository = SupportReviewRepository(_client);
  late final _orders = SupabaseSupportOrderRepository(_client);
  late Future<ReviewRow?> _future = _repository.fetch(widget.id);
  bool _busy = false;
  String? _error;

  void _refresh() => setState(() {
    _error = null;
    _future = _repository.fetch(widget.id);
  });

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        widget.admin ? '/admin-home?section=reviews' : '/support-reviews',
      );
    }
  }

  Future<void> _apply(
    ReviewRow row,
    String action, [
    ReviewRow values = const {},
  ]) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.update(row, action, values);
      if (mounted) _refresh();
    } catch (error) {
      if (mounted) setState(() => _error = reviewError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _dialog(
    ReviewRow row,
    String action,
    String title, {
    Map<String, String> choices = const {},
    bool points = false,
  }) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviewActionDialog(
        title: title,
        choices: choices,
        points: points,
        save: (fields) => _repository.update(
          row,
          action,
          action == 'classify'
              ? {...fields, 'p_category': fields['p_value']}
              : fields,
        ),
      ),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _conclude(ReviewRow row) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviewDecisionDialog(
        item: row,
        save: (fields) => _repository.update(row, 'conclude', fields),
        refreshQuote: () => _repository.fetch(widget.id),
      ),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _openOrder(ReviewRow row) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final orders = await _orders.fetchOrders(
        trackingCode: row['tracking_code'] as String? ?? '',
      );
      final order = orders
          .where((item) => item.id == row['order_id'])
          .firstOrNull;
      if (order == null) throw StateError('Order not found');
      if (mounted) {
        await showSupportOrderDetailDialog(
          context,
          order: order,
          repository: _orders,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không mở được đơn hàng. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _conversation(ReviewRow row, String side) async {
    var ticket = row['${side}_ticket_id'] as String?;
    if (ticket == null) {
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        await _repository.update(row, 'conversation', {'p_value': side});
        ticket =
            (await _repository.fetch(widget.id))?['${side}_ticket_id']
                as String?;
      } catch (error) {
        if (mounted) setState(() => _error = reviewError(error));
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    if (!mounted || ticket == null) return;
    await context.push(
      '${widget.admin ? '/admin-ticket' : '/support-ticket'}/$ticket',
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => SupportWorkspaceScaffold(
    activeSection: SupportWorkspaceSection.reviews,
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text(reviewTitle),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Làm mới',
                      onPressed: _busy ? null : _refresh,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      _error!,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                FutureBuilder(
                  future: _future,
                  builder: (_, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    final row = snapshot.data;
                    if (snapshot.hasError || row == null) {
                      return Center(
                        child: OutlinedButton(
                          onPressed: _refresh,
                          child: const Text('Không tải được hồ sơ. Thử lại'),
                        ),
                      );
                    }
                    return _body(row);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _body(ReviewRow row) {
    final orderId = row['order_id'] as String;
    final code = row['tracking_code'];
    final review = ReviewCasePanel(
      title: '$code · ${row['rating']}/5 sao',
      children: [
        Text(
          reviewDirections[row['direction']] ?? '—',
          style: AppTextStyles.labelMedium,
        ),
        Text('${row['sender_name'] ?? '—'} → ${row['recipient_name'] ?? '—'}'),
        Text(reviewDate(row['created_at']), style: AppTextStyles.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        SelectableText(
          (row['comment'] as String?)?.trim().isNotEmpty == true
              ? row['comment'] as String
              : 'Không có nhận xét',
          style: AppTextStyles.bodyLarge,
        ),
        if ((row['tags'] as List?)?.isNotEmpty == true)
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final tag in row['tags'] as List)
                Chip(label: Text(reviewTags[tag] ?? tag.toString())),
            ],
          ),
      ],
    );
    final evidence = ReviewCasePanel(
      title: 'Đối chiếu',
      children: [
        Text('Lấy hàng ${reviewDate(row['pickup_at'])}'),
        Text('Giao hàng ${reviewDate(row['delivered_at'])}'),
        Text('Giá trị hàng ${reviewMoney(row['goods_value'] as int)}'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: _busy ? null : () => _openOrder(row),
              child: const Text('Xem đơn'),
            ),
            OutlinedButton(
              onPressed: () => context.push(
                widget.admin
                    ? '/admin-home?section=journeys&q=$orderId'
                    : '/support-monitoring?order=$orderId',
              ),
              child: const Text('Tra cứu hành trình'),
            ),
            for (final risk in (row['risk_ids'] as List? ?? const []).indexed)
              TextButton(
                onPressed: () => context.push(
                  '${widget.admin ? '/admin-case' : '/support-case'}/${risk.$2}',
                ),
                child: Text('Sự cố ${risk.$1 + 1}'),
              ),
            for (final related in row['related_reviews'] as List? ?? const [])
              TextButton(
                onPressed: () => context.push(
                  '${widget.admin ? '/admin-review' : '/support-review'}/$related',
                ),
                child: const Text('Đánh giá chiều ngược lại'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SupportOrderProofs(orderId: orderId, repository: _orders),
      ],
    );
    final chats = ReviewCasePanel(
      title: 'Trao đổi riêng',
      children: [
        Text(
          '${row['sender_name'] ?? '—'} · ${row['sender_phone'] ?? 'Chưa có SĐT'}',
        ),
        Text(
          '${row['recipient_name'] ?? '—'} · ${row['recipient_phone'] ?? 'Chưa có SĐT'}',
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: _busy ? null : () => _conversation(row, 'customer'),
              child: const Text('Trao đổi với khách'),
            ),
            OutlinedButton(
              onPressed: _busy ? null : () => _conversation(row, 'driver'),
              child: const Text('Trao đổi với tài xế'),
            ),
          ],
        ),
      ],
    );
    final audit = ReviewCasePanel(
      title: 'Nhật ký nội bộ',
      children: [
        if (reviewRows(row['events']).isEmpty)
          const Text('Chưa có thao tác xử lý.'),
        for (final event in reviewRows(row['events'])) ReviewCaseEvent(event),
      ],
    );
    final actions = ReviewCaseActions(
      row: row,
      busy: _busy,
      onClaim: () => _apply(row, 'claim'),
      onConclude: () => _conclude(row),
      onDriverConversation: () => _conversation(row, 'driver'),
      onChange: (action, label, {choices, points}) => _dialog(
        row,
        action,
        label,
        choices: choices ?? const {},
        points: points ?? false,
      ),
    );
    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < 880) {
          return _stack([review, actions, evidence, chats, audit]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _stack([review, evidence, chats, audit])),
            const SizedBox(width: AppSpacing.lg),
            SizedBox(width: 340, child: actions),
          ],
        );
      },
    );
  }
}

Widget _stack(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final child in children)
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: child,
      ),
  ],
);
