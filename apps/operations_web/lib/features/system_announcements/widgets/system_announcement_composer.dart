import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../data/system_announcement_repository.dart';
import '../models/system_announcement.dart';
import '../system_announcement_strings.dart';
import 'system_announcement_panel.dart';

class SystemAnnouncementComposer extends StatefulWidget {
  const SystemAnnouncementComposer({
    super.key,
    required this.repository,
    required this.onSent,
  });

  final SystemAnnouncementRepository repository;
  final ValueChanged<SystemAnnouncement> onSent;

  @override
  State<SystemAnnouncementComposer> createState() =>
      _SystemAnnouncementComposerState();
}

class _SystemAnnouncementComposerState
    extends State<SystemAnnouncementComposer> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  AnnouncementTarget? _target;
  AnnouncementDraft? _lastAttempt;
  bool _confirming = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final target = _target;
    if (target == null ||
        _sending ||
        _confirming ||
        !_form.currentState!.validate()) {
      return;
    }
    final title = _title.text.trim();
    final body = _body.text.trim();
    final label = SystemAnnouncementStrings.sendTo(target.label);
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SoftMinimalismColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: SoftMinimalismRadius.card,
        ),
        title: Text(label, style: AppTextStyles.headingSmall),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              SystemAnnouncementStrings.confirm(target.label),
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(textStyle: AppTextStyles.labelMedium),
            onPressed: () => Navigator.pop(context, false),
            child: const Text(SystemAnnouncementStrings.cancel),
          ),
          FilledButton(
            style: _sendStyle,
            onPressed: () => Navigator.pop(context, true),
            child: Text(label),
          ),
        ],
      ),
    );
    _confirming = false;
    if (!mounted || confirmed != true) return;

    final previous = _lastAttempt;
    final draft =
        previous != null &&
            previous.target == target &&
            previous.title == title &&
            previous.body == body
        ? previous
        : AnnouncementDraft(
            requestId: const Uuid().v4(),
            target: target,
            title: title,
            body: body,
          );
    setState(() {
      _lastAttempt = draft;
      _sending = true;
      _error = null;
    });
    try {
      final receipt = await widget.repository.send(draft);
      if (!mounted) return;
      _form.currentState!.reset();
      _title.clear();
      _body.clear();
      setState(() {
        _target = null;
        _lastAttempt = null;
      });
      widget.onSent(receipt);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        final code = error is PostgrestException ? error.code : null;
        final message = error is PostgrestException ? error.message : null;
        _error = switch (message) {
          'SYSTEM_ANNOUNCEMENT_NO_RECIPIENTS' =>
            SystemAnnouncementStrings.noRecipients,
          'SYSTEM_ANNOUNCEMENT_REQUEST_CONFLICT' =>
            SystemAnnouncementStrings.requestConflict,
          'INVALID_SYSTEM_ANNOUNCEMENT' => SystemAnnouncementStrings.invalid,
          _ when code == '42501' => SystemAnnouncementStrings.forbidden,
          _ => SystemAnnouncementStrings.sendFailed,
        };
        if (message == 'SYSTEM_ANNOUNCEMENT_REQUEST_CONFLICT') {
          _lastAttempt = null;
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return SystemAnnouncementPanel(
      title: SystemAnnouncementStrings.compose,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              SystemAnnouncementStrings.audience,
              style: AppTextStyles.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final option in AnnouncementTarget.values)
                  ChoiceChip(
                    label: Text(option.label),
                    labelStyle: AppTextStyles.labelMedium,
                    selected: target == option,
                    showCheckmark: true,
                    selectedColor: SoftMinimalismColors.tint,
                    backgroundColor: SoftMinimalismColors.surface,
                    side: BorderSide(
                      color: target == option
                          ? SoftMinimalismColors.ink
                          : SoftMinimalismColors.outline,
                    ),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.md,
                    ),
                    onSelected: _sending
                        ? null
                        : (selected) => setState(
                            () => _target = selected ? option : null,
                          ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _field(
              controller: _title,
              label: SystemAnnouncementStrings.subject,
              empty: SystemAnnouncementStrings.requiredSubject,
              limit: 120,
            ),
            const SizedBox(height: AppSpacing.sm),
            _field(
              controller: _body,
              label: SystemAnnouncementStrings.message,
              empty: SystemAnnouncementStrings.requiredMessage,
              limit: 2000,
              lines: 4,
            ),
            if (_error case final error?) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              style: _sendStyle,
              onPressed: _sending || target == null ? null : _send,
              icon: const Icon(Icons.send_outlined, size: 18),
              label: Text(
                _sending
                    ? SystemAnnouncementStrings.sending
                    : target == null
                    ? SystemAnnouncementStrings.send
                    : SystemAnnouncementStrings.sendTo(target.label),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String empty,
    required int limit,
    int lines = 1,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: _sending,
      minLines: lines,
      maxLines: lines,
      maxLength: limit,
      style: AppTextStyles.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.bodyMedium,
        counterStyle: AppTextStyles.bodySmall,
        errorStyle: AppTextStyles.bodySmall,
        alignLabelWithHint: lines > 1,
        filled: true,
        fillColor: SoftMinimalismColors.background,
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: BorderSide(color: SoftMinimalismColors.outline),
        ),
        border: const OutlineInputBorder(borderRadius: AppRadius.lg),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return empty;
        return text.runes.length > limit
            ? SystemAnnouncementStrings.invalid
            : null;
      },
    );
  }
}

final _sendStyle = FilledButton.styleFrom(
  backgroundColor: SoftMinimalismColors.accent,
  foregroundColor: SoftMinimalismColors.ink,
  textStyle: AppTextStyles.labelLarge,
  minimumSize: const Size(48, 48),
  shape: const StadiumBorder(),
);
