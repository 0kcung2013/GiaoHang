import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = _title.text.trim();
    final body = _body.text.trim();
    final label = SystemAnnouncementStrings.sendTo(target.label);
    final targetTone = announcementTargetColor(target, isDark: isDark);
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark
            ? ReviewHudColors.surfaceStrong
            : SoftMinimalismColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: isDark
              ? BorderRadius.circular(8)
              : SoftMinimalismRadius.card,
          side: isDark
              ? const BorderSide(color: ReviewHudColors.borderStrong)
              : BorderSide.none,
        ),
        title: Row(
          children: [
            Icon(announcementTargetIcon(target), color: targetTone, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.headingSmall.copyWith(
                  color: isDark ? ReviewHudColors.text : null,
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? ReviewHudColors.surfaceSubtle
                      : AppColors.bgLight,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isDark ? ReviewHudColors.border : AppColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: isDark ? ReviewHudColors.text : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? ReviewHudColors.textSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                SystemAnnouncementStrings.confirm(target.label),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? ReviewHudColors.textSecondary : null,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: isDark ? ReviewHudColors.textSecondary : null,
              textStyle: AppTextStyles.labelMedium,
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text(SystemAnnouncementStrings.cancel),
          ),
          FilledButton(
            style: _sendStyle(isDark),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              style: AppTextStyles.labelLarge.copyWith(
                color: isDark ? ReviewHudColors.text : null,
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
                    isDark: isDark,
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
              style: AppTextStyles.labelSmall.copyWith(
                color: isDark
                    ? ReviewHudColors.textSecondary
                    : AppColors.textSecondary,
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
                    backgroundColor: isDark
                        ? ReviewHudColors.surfaceSubtle
                        : SoftMinimalismColors.background,
                    side: BorderSide(
                      color: isDark
                          ? ReviewHudColors.border
                          : SoftMinimalismColors.outline,
                    ),
                    labelStyle: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      letterSpacing: 0,
                      color: isDark
                          ? ReviewHudColors.textSecondary
                          : AppColors.textSecondary,
                    ),
                    label: Text(tpl.label),
                    onPressed: _sending ? null : () => _applyTemplate(tpl),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _field(
              isDark: isDark,
              controller: _title,
              label: SystemAnnouncementStrings.subject,
              empty: SystemAnnouncementStrings.requiredSubject,
              limit: 120,
            ),
            const SizedBox(height: AppSpacing.sm),
            _field(
              isDark: isDark,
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
                    color: (isDark ? ReviewHudColors.red : AppColors.error)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: (isDark ? ReviewHudColors.red : AppColors.error)
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    error,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? ReviewHudColors.red
                          : Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              style: _sendStyle(isDark),
              onPressed: _sending || target == null ? null : _send,
              icon: _sending
                  ? SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isDark
                            ? const Color(0xFF03101E)
                            : SoftMinimalismColors.ink,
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
    required bool isDark,
    required TextEditingController controller,
    required String label,
    required String empty,
    required int limit,
    int lines = 1,
  }) {
    final borderColor = isDark
        ? ReviewHudColors.border
        : SoftMinimalismColors.outline;
    final radius = isDark ? BorderRadius.circular(6) : AppRadius.lg;
    return TextFormField(
      controller: controller,
      readOnly: _sending,
      cursorColor: isDark ? ReviewHudColors.cyan : null,
      minLines: lines,
      maxLines: lines,
      maxLength: limit,
      style: AppTextStyles.bodyMedium.copyWith(
        color: isDark ? ReviewHudColors.text : null,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          color: isDark ? ReviewHudColors.textSecondary : null,
        ),
        floatingLabelStyle: isDark
            ? AppTextStyles.labelSmall.copyWith(color: ReviewHudColors.cyan)
            : null,
        counterStyle: AppTextStyles.bodySmall.copyWith(
          color: isDark ? ReviewHudColors.textMuted : null,
        ),
        errorStyle: AppTextStyles.bodySmall.copyWith(
          color: isDark ? ReviewHudColors.red : null,
        ),
        alignLabelWithHint: lines > 1,
        filled: true,
        fillColor: isDark
            ? ReviewHudColors.surfaceSubtle
            : SoftMinimalismColors.background,
        focusColor: isDark ? ReviewHudColors.surfaceSubtle : null,
        hoverColor: isDark ? const Color(0xFF0A1D3D) : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(
            color: isDark ? ReviewHudColors.cyan : AppColors.borderFocus,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(borderRadius: radius),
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

class _AudienceCard extends StatelessWidget {
  const _AudienceCard({
    required this.target,
    required this.selected,
    required this.isDark,
    required this.disabled,
    required this.onTap,
  });

  final AnnouncementTarget target;
  final bool selected;
  final bool isDark;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = announcementTargetColor(target, isDark: isDark);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? tone.withValues(alpha: isDark ? 0.2 : 0.14)
            : (isDark
                  ? ReviewHudColors.surfaceSubtle
                  : SoftMinimalismColors.surface),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected
                    ? tone
                    : (isDark
                          ? ReviewHudColors.border
                          : SoftMinimalismColors.outline),
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  announcementTargetIcon(target),
                  size: 18,
                  color: selected
                      ? tone
                      : (isDark
                            ? ReviewHudColors.textSecondary
                            : AppColors.textSecondary),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    target.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: selected
                          ? (isDark ? Colors.white : SoftMinimalismColors.ink)
                          : (isDark
                                ? ReviewHudColors.textSecondary
                                : SoftMinimalismColors.ink),
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.check_circle_rounded, size: 16, color: tone),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

ButtonStyle _sendStyle(bool isDark) => FilledButton.styleFrom(
  backgroundColor: isDark ? ReviewHudColors.cyan : SoftMinimalismColors.accent,
  foregroundColor: isDark ? const Color(0xFF03101E) : SoftMinimalismColors.ink,
  disabledBackgroundColor: isDark ? const Color(0x2200E5FF) : null,
  disabledForegroundColor: isDark ? ReviewHudColors.textMuted : null,
  textStyle: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
  minimumSize: const Size(48, 48),
  shape: RoundedRectangleBorder(
    borderRadius: isDark ? BorderRadius.circular(6) : AppRadius.full,
  ),
);
