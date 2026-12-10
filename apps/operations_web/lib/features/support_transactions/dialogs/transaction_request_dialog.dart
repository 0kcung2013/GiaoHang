import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';

Future<SupportTicketDraft?> showTransactionRequestDialog(
  BuildContext context,
  SupportTransaction tx,
) => showDialog<SupportTicketDraft>(
  context: context,
  builder: (_) => _RequestDialog(transaction: tx),
);

class _RequestDialog extends StatefulWidget {
  const _RequestDialog({required this.transaction});
  final SupportTransaction transaction;
  @override
  State<_RequestDialog> createState() => _RequestDialogState();
}

class _RequestDialogState extends State<_RequestDialog> {
  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  late final TextEditingController _subject;
  @override
  void initState() {
    super.initState();
    _subject = TextEditingController(
      text: TransactionStrings.requestSubject(
        widget.transaction.displayReference,
      ),
    );
  }

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final tx = widget.transaction;
    Navigator.pop(
      context,
      SupportTicketDraft(
        requesterId: tx.userId,
        orderId: tx.orderId,
        subject: _subject.text.trim(),
        priority: SupportTicketPriority.normal,
        message:
            '${tx.requestMarker}\n${TransactionUi.kind(tx)} · ${tx.displayReference}\n'
            'Số tiền: ${TransactionUi.money(tx.amount)}\n\n${_message.text.trim()}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: isDark
          ? reviewHudThemeData(Theme.of(context))
          : supportWorkThemeData(Theme.of(context)),
      child: Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        backgroundColor: isDark
            ? ReviewHudColors.surfaceStrong
            : SupportWorkColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: isDark
              ? BorderRadius.circular(8)
              : SupportWorkRadius.modalBorder,
          side: BorderSide(
            color: isDark
                ? ReviewHudColors.borderStrong
                : SupportWorkColors.borderStrong,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 700),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        TransactionStrings.request,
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
                    ),
                    IconButton(
                      tooltip: TransactionStrings.close,
                      onPressed: () => Navigator.pop(context),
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
                color: isDark
                    ? ReviewHudColors.border
                    : SupportWorkColors.border,
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.transaction.displayUser,
                          style: isDark
                              ? AppTextStyles.labelLarge.copyWith(
                                  color: ReviewHudColors.text,
                                )
                              : SupportWorkText.sans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: SupportWorkColors.text,
                                ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          widget.transaction.displayReference,
                          style: isDark
                              ? AppTextStyles.mono.copyWith(
                                  color: ReviewHudColors.cyan,
                                )
                              : SupportWorkText.mono(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: SupportWorkColors.cyan,
                                ),
                        ),
                        if (widget.transaction.trackingCode != null)
                          Text(
                            widget.transaction.trackingCode!,
                            style: isDark
                                ? AppTextStyles.bodySmall.copyWith(
                                    color: ReviewHudColors.textSecondary,
                                  )
                                : SupportWorkText.sans(
                                    fontSize: 12.5,
                                    color: SupportWorkColors.textSecondary,
                                  ),
                          ),
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          controller: _subject,
                          maxLength: 160,
                          style: isDark
                              ? AppTextStyles.bodyMedium.copyWith(
                                  color: ReviewHudColors.text,
                                )
                              : SupportWorkText.sans(
                                  fontSize: 13.5,
                                  color: SupportWorkColors.text,
                                ),
                          decoration: const InputDecoration(
                            labelText: TransactionStrings.subject,
                          ),
                          validator: (v) => (v ?? '').trim().length < 3
                              ? TransactionStrings.enterSubject
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          key: const Key('transaction-request-message'),
                          controller: _message,
                          minLines: 3,
                          maxLines: 6,
                          maxLength: 3000,
                          style: isDark
                              ? AppTextStyles.bodyMedium.copyWith(
                                  color: ReviewHudColors.text,
                                )
                              : SupportWorkText.sans(
                                  fontSize: 13.5,
                                  color: SupportWorkColors.text,
                                ),
                          decoration: const InputDecoration(
                            labelText: TransactionStrings.issue,
                          ),
                          validator: (v) => (v ?? '').trim().length < 3
                              ? TransactionStrings.enterIssue
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.add_comment_outlined),
                    label: const Text(TransactionStrings.saveRequest),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
