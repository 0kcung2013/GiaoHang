import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';
import '../constants/support_returns_strings.dart';
import '../models/support_return_record.dart';

class SupportReturnDisputeDialog extends StatefulWidget {
  const SupportReturnDisputeDialog({
    required this.record,
    required this.onSave,
    super.key,
  });
  final SupportReturnRecord record;
  final Future<void> Function(SupportTicketDraft) onSave;

  @override
  State<SupportReturnDisputeDialog> createState() => _DisputeDialogState();
}

class _DisputeDialogState extends State<SupportReturnDisputeDialog> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  String? _requester;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final parties = <String, String>{
      if (record.order.customerId != null)
        record.order.customerId!:
            '${SupportReturnsStrings.customer} · ${record.order.information.customer?.name ?? SupportReturnsStrings.unknownName}',
      if (record.order.driverId == record.mission.driverId)
        record.mission.driverId:
            '${SupportReturnsStrings.driver} · ${record.driverName ?? SupportReturnsStrings.unknownName}',
    };
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        backgroundColor: SupportWorkColors.panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: SupportWorkRadius.modalBorder,
          side: BorderSide(color: SupportWorkColors.border),
        ),
        title: Text(
          SupportReturnsStrings.createDispute,
          style: SupportWorkText.sans(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: SupportWorkColors.text,
          ),
        ),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SupportWorkTag(
                      label: record.order.trackingCode,
                      foreground: SupportWorkColors.cyan,
                      background: SupportWorkColors.cyanSoft,
                      border: SupportWorkColors.cyanBorder,
                      mono: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<String>(
                    key: const Key('return-dispute-requester'),
                    isExpanded: true,
                    dropdownColor: SupportWorkColors.panel,
                    style: SupportWorkText.sans(
                      fontSize: 13.5,
                      color: SupportWorkColors.text,
                    ),
                    decoration: const InputDecoration(
                      labelText: SupportReturnsStrings.requester,
                    ),
                    items: [
                      for (final entry in parties.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _requester = value),
                    validator: (value) => value == null
                        ? SupportReturnsStrings.requesterRequired
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    key: const Key('return-dispute-description'),
                    controller: _description,
                    enabled: !_saving,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 4000,
                    style: SupportWorkText.sans(
                      fontSize: 13.5,
                      color: SupportWorkColors.text,
                    ),
                    decoration: const InputDecoration(
                      labelText: SupportReturnsStrings.description,
                      hintText: SupportReturnsStrings.descriptionHint,
                    ),
                    validator: (value) => (value ?? '').trim().length < 10
                        ? SupportReturnsStrings.descriptionRequired
                        : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: SupportWorkColors.errorSoft,
                          borderRadius: SupportWorkRadius.controlBorder,
                          border: Border.all(
                            color: SupportWorkColors.errorBorder,
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: SupportWorkText.sans(
                            fontSize: 12.5,
                            color: SupportWorkColors.error,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text(SupportReturnsStrings.cancel),
          ),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SupportWorkColors.textOnCyan,
                    ),
                  )
                : const Icon(Icons.add_comment_outlined, size: 18),
            label: const Text(SupportReturnsStrings.save),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    // Open cases are reused rather than silently creating another conversation.
    if (widget.record.openDisputes.any(
      (ticket) => ticket.requesterId == _requester,
    )) {
      setState(() => _error = SupportReturnsStrings.duplicate);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        SupportTicketDraft(
          requesterId: _requester!,
          orderId: widget.record.order.id,
          subject: SupportReturnsStrings.disputeSubject,
          message: _description.text.trim(),
          priority: SupportTicketPriority.high,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = SupportReturnsStrings.saveError;
          _saving = false;
        });
      }
    }
  }
}
