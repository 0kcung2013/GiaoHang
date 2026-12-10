import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../support/widgets/support_lookup_panel.dart';
import '../../support/widgets/support_work_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/dialogs/support_order_detail_dialog.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';
import '../data/transaction_repository.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import '../widgets/transaction_facts.dart';
import '../widgets/transaction_hud.dart';
import '../widgets/transaction_status.dart';
import 'transaction_request_dialog.dart';

class TransactionDetailDialog extends StatefulWidget {
  const TransactionDetailDialog({
    required this.transaction,
    required this.repository,
    required this.serverNow,
    this.orderRepository,
    this.asPanel = false,
    this.embedded = false,
    this.darkHud = false,
    this.onClose,
    super.key,
  });
  final SupportTransaction transaction;
  final TransactionRepository repository;
  final SupportOrderRepository? orderRepository;
  final DateTime serverNow;
  final bool asPanel;
  final bool embedded;
  final bool darkHud;
  final VoidCallback? onClose;
  @override
  State<TransactionDetailDialog> createState() =>
      _TransactionDetailDialogState();
}

class _TransactionDetailDialogState extends State<TransactionDetailDialog> {
  late Future<List<TransactionRequest>?> _requests;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _requests = _loadRequests();
  }

  @override
  void didUpdateWidget(covariant TransactionDetailDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transaction.key != widget.transaction.key) {
      _error = null;
      _requests = _loadRequests();
    }
  }

  Future<List<TransactionRequest>?> _loadRequests() async {
    try {
      return await widget.repository.fetchRequests(widget.transaction);
    } catch (_) {
      return null;
    }
  }

  Future<void> _openOrder() async {
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final order = await widget.repository.fetchOrder(
        widget.transaction.orderId!,
      );
      if (!mounted) return;
      await showSupportOrderDetailDialog(
        context,
        order: order,
        repository:
            widget.orderRepository ??
            SupabaseSupportOrderRepository(Supabase.instance.client),
        asPanel: true,
        darkHud: isDark,
      );
    } catch (_) {
      if (mounted) setState(() => _error = TransactionStrings.orderError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createRequest() async {
    final draft = await showTransactionRequestDialog(
      context,
      widget.transaction,
    );
    if (!mounted || draft == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.createRequest(draft);
      if (!mounted) return;
      setState(() {
        _requests = _loadRequests();
      });
    } catch (_) {
      if (mounted) setState(() => _error = TransactionStrings.createError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    final lightTone = transactionStatusLightTone(tx.status);
    final tone = isDark ? transactionStatusHudColor(tx.status) : lightTone.fg;
    final content = Column(
      children: [
        Container(
          color: isDark
              ? ReviewHudColors.surfaceStrong
              : SupportWorkColors.panel,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? tone.withValues(alpha: 0.16)
                      : lightTone.bg,
                  borderRadius: isDark
                      ? AppRadius.md
                      : SupportWorkRadius.controlBorder,
                  border: Border.all(
                    color: isDark
                        ? tone.withValues(alpha: 0.45)
                        : lightTone.border,
                  ),
                ),
                child: Icon(Icons.receipt_long_outlined, color: tone),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TransactionStrings.detail,
                      style: isDark
                          ? AppTextStyles.headingSmall.copyWith(
                              color: ReviewHudColors.text,
                            )
                          : SupportWorkText.sans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            ),
                    ),
                    Text(
                      TransactionUi.kind(tx),
                      style: isDark
                          ? AppTextStyles.bodySmall.copyWith(
                              color: ReviewHudColors.textSecondary,
                            )
                          : SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.textSecondary,
                            ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: TransactionStrings.close,
                onPressed: _close,
                color: isDark
                    ? ReviewHudColors.textSecondary
                    : SupportWorkColors.textSecondary,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        Divider(
          height: 1,
          color: isDark ? ReviewHudColors.border : SupportWorkColors.border,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      TransactionUi.money(tx.amount),
                      style: isDark
                          ? AppTextStyles.displayMedium.copyWith(color: tone)
                          : SupportWorkText.mono(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: tone,
                            ),
                    ),
                    TransactionStatus(tx.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                TransactionFacts(transaction: tx, serverNow: widget.serverNow),
                const SizedBox(height: AppSpacing.xl),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    if (tx.orderId != null)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _openOrder,
                        icon: const Icon(Icons.inventory_2_outlined),
                        label: Text(
                          tx.trackingCode ?? TransactionStrings.openOrder,
                        ),
                      ),
                    FilledButton.icon(
                      onPressed: _busy ? null : _createRequest,
                      icon: const Icon(Icons.add_comment_outlined),
                      label: const Text(TransactionStrings.request),
                    ),
                  ],
                ),
                if (_busy)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: LinearProgressIndicator(
                      color: isDark
                          ? ReviewHudColors.cyan
                          : SupportWorkColors.cyan,
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Text(
                      _error!,
                      style: isDark
                          ? AppTextStyles.bodySmall.copyWith(
                              color: ReviewHudColors.red,
                            )
                          : SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.error,
                            ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  TransactionStrings.requests,
                  style: isDark
                      ? AppTextStyles.headingSmall.copyWith(
                          color: ReviewHudColors.text,
                        )
                      : SupportWorkText.sans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FutureBuilder<List<TransactionRequest>?>(
                  future: _requests,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return LinearProgressIndicator(
                        color: isDark
                            ? ReviewHudColors.cyan
                            : SupportWorkColors.cyan,
                      );
                    }
                    if (snapshot.hasError || snapshot.data == null) {
                      return TextButton.icon(
                        onPressed: () => setState(() {
                          _requests = _loadRequests();
                        }),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text(TransactionStrings.requestError),
                      );
                    }
                    final requests = snapshot.data!;
                    if (requests.isEmpty) {
                      return Text(
                        TransactionStrings.noRequests,
                        style: isDark
                            ? AppTextStyles.bodySmall.copyWith(
                                color: ReviewHudColors.textMuted,
                              )
                            : SupportWorkText.sans(
                                fontSize: 12.5,
                                color: SupportWorkColors.textMuted,
                              ),
                      );
                    }
                    return Column(
                      children: [
                        for (final request in requests)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.forum_outlined,
                              color: isDark
                                  ? ReviewHudColors.cyan
                                  : SupportWorkColors.cyan,
                            ),
                            title: Text(
                              request.subject,
                              style: isDark
                                  ? AppTextStyles.labelMedium.copyWith(
                                      color: ReviewHudColors.text,
                                    )
                                  : SupportWorkText.sans(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: SupportWorkColors.text,
                                    ),
                            ),
                            subtitle: Text(
                              TransactionUi.status(request.status),
                              style: isDark
                                  ? AppTextStyles.bodySmall.copyWith(
                                      color: ReviewHudColors.textSecondary,
                                    )
                                  : SupportWorkText.sans(
                                      fontSize: 12,
                                      color: SupportWorkColors.textSecondary,
                                    ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: isDark
                                  ? ReviewHudColors.cyan
                                  : SupportWorkColors.textMuted,
                            ),
                            onTap: () {
                              final router = GoRouter.of(context);
                              if (!widget.embedded) Navigator.pop(context);
                              router.push('/support-ticket/${request.id}');
                            },
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
    if (widget.embedded) return content;
    if (widget.asPanel) {
      return SupportLookupPanel(width: 520, darkHud: isDark, child: content);
    }
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: isDark
          ? ReviewHudColors.bgBase
          : SupportWorkColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: isDark ? AppRadius.xl : SupportWorkRadius.modalBorder,
        side: BorderSide(
          color: isDark
              ? ReviewHudColors.borderStrong
              : SupportWorkColors.borderStrong,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 800),
        child: content,
      ),
    );
  }
}
