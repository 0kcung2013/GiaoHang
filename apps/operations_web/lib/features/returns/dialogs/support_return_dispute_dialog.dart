import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/models/support_ticket.dart';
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
        title: const Text(SupportReturnsStrings.createDispute),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    record.order.trackingCode,
                    style: AppTextStyles.headingSmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<String>(
                    key: const Key('return-dispute-requester'),
                    isExpanded: true,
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
                    decoration: const InputDecoration(
                      labelText: SupportReturnsStrings.description,
                      hintText: SupportReturnsStrings.descriptionHint,
                    ),
                    validator: (value) => (value ?? '').trim().length < 10
                        ? SupportReturnsStrings.descriptionRequired
                        : null,
                  ),
                  if (_error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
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
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_comment_outlined),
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
