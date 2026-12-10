import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../support/widgets/support_work_theme.dart';
import '../data/system_announcement_repository.dart';
import '../models/system_announcement.dart';
import '../system_announcement_strings.dart';
import 'system_announcement_hud.dart';
import 'system_announcement_panel.dart';

class SystemAnnouncementComposer extends StatefulWidget {
  const SystemAnnouncementComposer({
    super.key,
    required this.repository,
    required this.onSent,
    this.prefill,
  });

  final SystemAnnouncementRepository repository;
  final ValueChanged<SystemAnnouncement> onSent;
  final ({int token, AnnouncementTarget target, String title, String body})?
  prefill;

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
  void initState() {
    super.initState();
    _title.addListener(_onDraftChanged);
    _body.addListener(_onDraftChanged);
  }

  @override
  void didUpdateWidget(covariant SystemAnnouncementComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final prefill = widget.prefill;
    if (prefill != null && prefill.token != oldWidget.prefill?.token) {
      setState(() {
        _target = prefill.target;
        _title.text = prefill.title;
        _body.text = prefill.body;
        _error = null;
      });
    }
  }

  void _onDraftChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.removeListener(_onDraftChanged);
    _body.removeListener(_onDraftChanged);
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _applyTemplate(
    ({String label, AnnouncementTarget target, String title, String body})
    template,
  ) {
    if (_sending) return;
    setState(() {
      _target = template.target;
      _title.text = template.title;
      _body.text = template.body;
      _error = null;
    });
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
    final targetTone = announcementTargetColor(target);
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: SupportWorkColors.modalOverlay,
      builder: (context) => AlertDialog(
        backgroundColor: SupportWorkColors.panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: SupportWorkRadius.modalBorder,
          side: BorderSide(color: SupportWorkColors.border),
        ),
        title: Row(
          children: [
            Icon(announcementTargetIcon(target), color: targetTone, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: SupportWorkText.sans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.text,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SupportWorkColors.bgPage,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        color: SupportWorkColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                SystemAnnouncementStrings.confirm(target.label),
                style: SupportWorkText.sans(
                  fontSize: 13.5,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: SupportWorkColors.textSecondary,
              textStyle: SupportWorkText.sans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text(SystemAnnouncementStrings.cancel),
          ),
          FilledButton(
            style: _sendStyle(),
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
      subtitle:
          'Chọn đúng vai trò nhận và kiểm tra bản xem trước trước khi phát',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              SystemAnnouncementStrings.audience,
              style: SupportWorkText.sans(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.text,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final option in AnnouncementTarget.values)
                  _AudienceCard(
                    target: option,
                    selected: target == option,
                    disabled: _sending,
                    onTap: () => setState(
                      () => _target = target == option ? null : option,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Mẫu nhanh',
              style: SupportWorkText.sans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tpl in systemAnnouncementTemplates)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: SupportWorkColors.bgPage,
                    side: const BorderSide(color: SupportWorkColors.border),
                    shape: const RoundedRectangleBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                    ),
                    labelStyle: SupportWorkText.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: SupportWorkColors.textSecondary,
                    ),
                    label: Text(tpl.label),
                    onPressed: _sending ? null : () => _applyTemplate(tpl),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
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
              lines: 3,
            ),
            if (_error case final error?) ...[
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
                    border: Border.all(color: SupportWorkColors.errorBorder),
                  ),
                  child: Text(
                    error,
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      color: SupportWorkColors.error,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              style: _sendStyle(),
              onPressed: _sending || target == null ? null : _send,
              icon: _sending
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SupportWorkColors.textOnCyan,
                      ),
                    )
                  : const Icon(Icons.send_outlined, size: 18),
              label: Text(
                _sending
                    ? SystemAnnouncementStrings.sending
                    : target == null
                    ? SystemAnnouncementStrings.send
                    : SystemAnnouncementStrings.sendTo(target.label),
              ),
            ),
            if (_title.text.trim().isNotEmpty ||
                _body.text.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              SystemAnnouncementPreviewCard(
                target: target,
                title: _title.text,
                body: _body.text,
              ),
            ],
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
  }) => TextFormField(
    controller: controller,
    readOnly: _sending,
    cursorColor: SupportWorkColors.cyan,
    minLines: lines,
    maxLines: lines,
    maxLength: limit,
    style: SupportWorkText.sans(
      fontSize: 13.5,
      color: SupportWorkColors.text,
    ),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: SupportWorkText.sans(
        fontSize: 13,
        color: SupportWorkColors.textSecondary,
      ),
      floatingLabelStyle: SupportWorkText.sans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: SupportWorkColors.cyan,
      ),
      counterStyle: SupportWorkText.mono(
        fontSize: 11.5,
        color: SupportWorkColors.textMuted,
      ),
      errorStyle: SupportWorkText.sans(
        fontSize: 12,
        color: SupportWorkColors.error,
      ),
      alignLabelWithHint: lines > 1,
      filled: true,
      fillColor: SupportWorkColors.bgPage,
      hoverColor: SupportWorkColors.bgPage,
      enabledBorder: const OutlineInputBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        borderSide: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: SupportWorkRadius.controlBorder,
        borderSide: BorderSide(color: SupportWorkColors.cyan, width: 1.5),
      ),
      border: const OutlineInputBorder(
        borderRadius: SupportWorkRadius.controlBorder,
      ),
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

class _AudienceCard extends StatelessWidget {
  const _AudienceCard({
    required this.target,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final AnnouncementTarget target;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = announcementTargetPalette(target);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? palette.bg : SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          child: Container(
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: selected ? palette.fg : SupportWorkColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  announcementTargetIcon(target),
                  size: 18,
                  color: selected
                      ? palette.fg
                      : SupportWorkColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    target.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 13,
                      color: selected
                          ? SupportWorkColors.text
                          : SupportWorkColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.check_circle_rounded, size: 16, color: palette.fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

ButtonStyle _sendStyle() => FilledButton.styleFrom(
  backgroundColor: SupportWorkColors.cyan,
  foregroundColor: SupportWorkColors.textOnCyan,
  disabledBackgroundColor: SupportWorkColors.cyan.withValues(alpha: 0.35),
  disabledForegroundColor: SupportWorkColors.textOnCyan,
  textStyle: SupportWorkText.sans(
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
    color: SupportWorkColors.textOnCyan,
  ),
  minimumSize: const Size(48, 46),
  shape: const RoundedRectangleBorder(
    borderRadius: SupportWorkRadius.controlBorder,
  ),
);
