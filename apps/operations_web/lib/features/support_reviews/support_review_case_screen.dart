import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/dialogs/support_simulated_call_dialog.dart';
import '../support/widgets/support_lookup_rows.dart';
import '../support/widgets/support_work_theme.dart';
import '../support/widgets/support_workspace_scaffold.dart';
import '../support_orders/data/support_order_repository.dart';
import '../support_orders/dialogs/support_order_detail_dialog.dart';
import '../support_orders/widgets/support_order_proofs.dart';
import 'review_case_panels.dart';
import 'review_decision_dialog.dart';
import 'support_review_labels.dart';
import 'support_review_repository.dart';
import 'twin/review_hud_theme.dart';
import 'widgets/review_case_sections.dart';
import 'widgets/review_ops_style.dart';

const _reviewCallQuickNotes = <String>[
  'Đã gọi đối chiếu với khách hàng về đánh giá và bằng chứng giao hàng.',
  'Tài xế xác nhận tình huống giao nhận, đang chờ bổ sung bằng chứng.',
  'Đã xác minh hai bên, đủ căn cứ để kết luận hồ sơ đánh giá.',
  'Đã gọi 2 lần nhưng không nghe máy, chuyển trạng thái chờ phản hồi.',
];

class SupportReviewCaseScreen extends StatefulWidget {
  const SupportReviewCaseScreen({
    required this.id,
    this.admin = false,
    this.embedded = false,
    this.repository,
    this.onClose,
    this.onChanged,
    super.key,
  });
  final String id;
  final bool admin;
  final bool embedded;
  final SupportReviewRepository? repository;
  final VoidCallback? onClose;
  final VoidCallback? onChanged;

  @override
  State<SupportReviewCaseScreen> createState() =>
      _SupportReviewCaseScreenState();
}

class _SupportReviewCaseScreenState extends State<SupportReviewCaseScreen> {
  late final _client = Supabase.instance.client;
  late final _repository =
      widget.repository ?? SupportReviewRepository(_client);
  late final _orders = SupabaseSupportOrderRepository(_repository.client);
  late Future<ReviewRow?> _future = _repository.fetch(widget.id);
  bool _busy = false;
  String? _error;

  void _refresh() => setState(() {
    _error = null;
    _future = _repository.fetch(widget.id);
  });

  void _back() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        widget.admin ? '/admin-home?section=reviews' : '/support-reviews',
      );
    }
  }

  void _changed() {
    if (!mounted) return;
    _refresh();
    widget.onChanged?.call();
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          duration: const Duration(seconds: 3),
        ),
      );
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
      _changed();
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
    if (changed == true) _changed();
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
    if (changed == true) _changed();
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
          asPanel: !widget.admin,
          darkHud: widget.admin || Theme.of(context).brightness == Brightness.dark,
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

  void _openSimulatedCall(ReviewRow row, String side) {
    final isCustomerToDriver = row['direction'] != 'driver_to_customer';
    final isCustomer = side == 'customer';
    final rawName =
        (isCustomer
                ? (isCustomerToDriver
                      ? row['sender_name']
                      : row['recipient_name'])
                : (isCustomerToDriver
                      ? row['recipient_name']
                      : row['sender_name']))
            as String?;
    final name = rawName != null && rawName.trim().isNotEmpty
        ? rawName.trim()
        : (isCustomer ? 'Khách hàng' : 'Tài xế');
    final phone =
        ((isCustomer
                    ? (isCustomerToDriver
                          ? row['sender_phone']
                          : row['recipient_phone'])
                    : (isCustomerToDriver
                          ? row['recipient_phone']
                          : row['sender_phone']))
                as String?)
            ?.trim() ??
        '';
    final state = row['state'] as String?;
    final canSave =
        row['mine'] == true &&
        state != null &&
        state != 'new' &&
        state != 'closed';
    final saveNoteHint = canSave
        ? null
        : state == 'closed'
        ? 'Hồ sơ đã đóng nên không thể lưu thêm nhật ký cuộc gọi.'
        : 'Nhận xử lý hồ sơ để lưu nhật ký cuộc gọi vào mục Ghi chú & Lịch sử.';

    unawaited(
      showSupportSimulatedCallDialog(
        context,
        target: SupportCallTarget(
          name: name,
          phone: phone,
          roleLabel: isCustomer ? 'Khách hàng' : 'Tài xế',
          isDriver: !isCustomer,
          orderCode: (row['tracking_code'] as String?)?.trim(),
        ),
        canSaveInternalNote: canSave,
        onSaveInternalNote: canSave ? (note) => _saveCallNote(row, note) : null,
        quickNotes: _reviewCallQuickNotes,
        saveNoteHint: saveNoteHint,
        onOpenChat: () => _conversation(row, side),
      ),
    );
  }

  Future<void> _saveCallNote(ReviewRow row, String note) async {
    final state = row['state'] as String?;
    if (row['mine'] != true ||
        state == null ||
        state == 'new' ||
        state == 'closed') {
      throw StateError('Review case is not claimable for internal notes');
    }
    await _repository.update(row, 'state', {'p_value': state, 'p_reason': note});
    _changed();
  }

  void _handlePrimaryAction(ReviewRow row) {
    final state = row['state'] as String?;
    final appeal = row['appeal_state'] == 'pending';
    if (appeal) {
      _dialog(
        row,
        'resolve_appeal',
        'Giải quyết kháng cáo',
        choices: const {
          'upheld': 'Giữ nguyên vi phạm',
          'revoked': 'Gỡ vi phạm',
        },
      );
    } else if (state == 'new') {
      _apply(row, 'claim');
    } else {
      _conclude(row);
    }
  }

  void _handleInternalNote(ReviewRow row, String note) {
    final state = row['state'] as String?;
    if (row['mine'] == true && state != 'closed') {
      _apply(row, 'state', {'p_value': state, 'p_reason': note});
    } else {
      _showSnack('Hãy nhận xử lý hồ sơ trước khi lưu ghi chú nội bộ.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _compactCase();
    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.reviews,
      body: !widget.admin
          ? Theme(
              data: supportWorkThemeData(Theme.of(context)),
              child: ReviewOpsTheme(
                palette: ReviewOpsPalette.light,
                child: SupportWorkBackdrop(child: _compactCase()),
              ),
            )
          : ReviewOpsTheme(
              palette: ReviewOpsPalette.commandHud,
              child: ReviewHudBackdrop(
                child: ListView(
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
                                  color: ReviewHudColors.cyan,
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
                                    color: ReviewHudColors.red,
                                  ),
                                ),
                              ),
                            FutureBuilder(
                              future: _future,
                              builder: (_, snapshot) {
                                if (snapshot.connectionState !=
                                    ConnectionState.done) {
                                  return const LinearProgressIndicator(
                                    minHeight: 2,
                                    color: ReviewHudColors.cyan,
                                    backgroundColor:
                                        ReviewHudColors.surfaceSubtle,
                                  );
                                }
                                final row = snapshot.data;
                                if (snapshot.hasError || row == null) {
                                  return Center(
                                    child: OutlinedButton(
                                      onPressed: _refresh,
                                      child: const Text(
                                        'Không tải được hồ sơ. Thử lại',
                                      ),
                                    ),
                                  );
                                }
                                return _adminBody(row);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _compactCase() {
    final p = ReviewOpsPalette.of(context);
    return ColoredBox(
      color: p.workspaceBg,
      child: FutureBuilder<ReviewRow?>(
        future: _future,
        builder: (_, snapshot) {
          final row = snapshot.data;
          if (row == null) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ReviewCaseHeaderCard(
                        row: null,
                        busy: _busy,
                        onCallCustomer: null,
                        onCallDriver: null,
                        onPrimaryAction: null,
                        onOpenOrder: null,
                        onRefresh: _refresh,
                        onClose: _back,
                      ),
                      if (snapshot.connectionState != ConnectionState.done)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: LinearProgressIndicator(
                            minHeight: 2,
                            color: p.accent,
                          ),
                        )
                      else
                        Expanded(
                          child: SupportLookupState(
                            'Không tải được hồ sơ',
                            onRetry: _refresh,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }
          return ListView(
            key: PageStorageKey('review-detail-${widget.id}'),
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ReviewCaseHeaderCard(
                        row: row,
                        busy: _busy,
                        onCallCustomer: () =>
                            _openSimulatedCall(row, 'customer'),
                        onCallDriver: () => _openSimulatedCall(row, 'driver'),
                        onPrimaryAction: () => _handlePrimaryAction(row),
                        onOpenOrder: () => _openOrder(row),
                        onRefresh: _refresh,
                        onClose: _back,
                      ),
                      if (snapshot.connectionState != ConnectionState.done)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: LinearProgressIndicator(
                            minHeight: 2,
                            color: p.accent,
                          ),
                        ),
                      if (_error != null)
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.criticalBg,
                            borderRadius: AppRadius.sm,
                            border: Border.all(color: p.criticalBorder),
                          ),
                          child: Text(
                            _error!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: p.criticalText,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      _supportBody(row),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _supportBody(ReviewRow row) {
    final orderId = row['order_id'] as String;
    final actions = ReviewCaseActions(
      row: row,
      showPrimary: false,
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

    final extraLinks = <Widget>[
      for (final risk in (row['risk_ids'] as List? ?? const []).indexed)
        TextButton(
          onPressed: () => context.push('/support-case/${risk.$2}'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 28),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          child: Text('Sự cố ${risk.$1 + 1}'),
        ),
      for (final related in row['related_reviews'] as List? ?? const [])
        TextButton(
          onPressed: () => context.push('/support-review/$related'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 28),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          child: const Text('Chiều ngược lại'),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReviewTripSummaryCard(
          row: row,
          busy: _busy,
          extraLinks: extraLinks,
          onCallDriver: () => _openSimulatedCall(row, 'driver'),
          onCallCustomer: () => _openSimulatedCall(row, 'customer'),
          onOpenJourney: () =>
              context.push('/support-monitoring?order=$orderId'),
        ),
        const SizedBox(height: 14),
        ReviewFeedbackCard(
          row: row,
          proofsWidget: Builder(
            builder: (_) =>
                SupportOrderProofs(orderId: orderId, repository: _orders),
          ),
        ),
        const SizedBox(height: 14),
        ReviewActivityTabsCard(
          events: reviewRows(row['events']),
          busy: _busy,
          onSubmitNote: (note) => _handleInternalNote(row, note),
          onCustomerChat: () => _conversation(row, 'customer'),
          onDriverChat: () => _conversation(row, 'driver'),
          actionsChild: actions,
        ),
      ],
    );
  }

  Widget _adminBody(ReviewRow row) {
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
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in row['tags'] as List)
                  Chip(
                    backgroundColor: ReviewHudColors.surfaceSubtle,
                    side: const BorderSide(color: ReviewHudColors.border),
                    labelStyle: AppTextStyles.labelSmall.copyWith(
                      color: ReviewHudColors.cyan,
                    ),
                    label: Text(reviewTags[tag] ?? tag.toString()),
                  ),
              ],
            ),
          ),
      ],
    );
    final evidence = ReviewCasePanel(
      title: 'Đối chiếu',
      children: [
        Text('Lấy hàng ${reviewDate(row['pickup_at'])}'),
        Text('Giao hàng ${reviewDate(row['delivered_at'])}'),
        Text(
          'Giá trị hàng ${reviewMoney((row['goods_value'] as num?)?.toInt() ?? 0)}',
        ),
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
              onPressed: () =>
                  context.push('/admin-home?section=journeys&q=$orderId'),
              child: const Text('Tra cứu hành trình'),
            ),
            for (final risk in (row['risk_ids'] as List? ?? const []).indexed)
              TextButton(
                onPressed: () => context.push('/admin-case/${risk.$2}'),
                child: Text('Sự cố ${risk.$1 + 1}'),
              ),
            for (final related in row['related_reviews'] as List? ?? const [])
              TextButton(
                onPressed: () => context.push('/admin-review/$related'),
                child: const Text('Đánh giá chiều ngược lại'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Builder(
          builder: (_) =>
              SupportOrderProofs(orderId: orderId, repository: _orders),
        ),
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
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _openSimulatedCall(row, 'customer'),
              icon: const Icon(CupertinoIcons.phone_fill, size: 14),
              label: const Text('Gọi khách (Demo)'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _openSimulatedCall(row, 'driver'),
              icon: const Icon(CupertinoIcons.phone_fill, size: 14),
              label: const Text('Gọi tài xế (Demo)'),
            ),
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
      showPrimary: true,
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
