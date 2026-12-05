import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../support/widgets/support_lookup_panel.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/account_strings.dart';
import '../data/account_control_repository.dart';
import '../models/staff_account.dart';
import '../utils/account_ui.dart';
import '../widgets/account_hud.dart';
import '../widgets/account_list.dart';
import 'account_decision_dialog.dart';

class AccountHistoryDialog extends StatefulWidget {
  const AccountHistoryDialog({
    super.key,
    required this.account,
    required this.repository,
    required this.isAdmin,
    this.riskReportId,
    this.ticketId,
    this.asPanel = false,
    this.embedded = false,
    this.darkHud = false,
    this.onClose,
    this.onChanged,
  });
  final StaffAccount account;
  final AccountControlRepository repository;
  final bool isAdmin;
  final bool asPanel;
  final bool embedded;
  final bool darkHud;
  final VoidCallback? onClose;
  final VoidCallback? onChanged;
  final String? riskReportId, ticketId;
  @override
  State<AccountHistoryDialog> createState() => _AccountHistoryDialogState();
}

class _AccountHistoryDialogState extends State<AccountHistoryDialog> {
  final List<AccountEvent> _events = [];
  bool _loading = true, _failed = false, _hasMore = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    setState(() {
      if (reset) _events.clear();
      _loading = true;
      _failed = false;
    });
    try {
      final result = await widget.repository.history(
        widget.account.id,
        before: _events.lastOrNull?.sequence,
      );
      if (!mounted) return;
      setState(() {
        _events.addAll(result.rows);
        _hasMore = result.hasMore;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(String action) async {
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    final applied = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final dialog = AccountDecisionDialog(
          account: widget.account,
          action: action,
          repository: widget.repository,
          riskReportId: widget.riskReportId,
          ticketId: widget.ticketId,
        );
        return isDark
            ? Theme(
                data: reviewHudThemeData(Theme.of(dialogContext)),
                child: dialog,
              )
            : dialog;
      },
    );
    if (!mounted) return;
    if (widget.embedded) {
      // Reload directory and event trail even after ambiguous outcomes.
      widget.onChanged?.call();
      await _load(reset: true);
      return;
    }
    // Reload the directory even after an ambiguous result; the underlying state may have changed.
    Navigator.pop(context, applied == true);
  }

  void _openCase(AccountEvent event, bool risk) {
    final id = risk ? event.riskReportId : event.ticketId;
    final router = GoRouter.of(context);
    if (!widget.embedded) Navigator.pop(context);
    router.push(
      '${widget.isAdmin ? '/admin' : '/support'}-${risk ? 'case' : 'ticket'}/$id',
    );
  }

  Color _actionColor(String action, bool isDark) => switch (action) {
    'disable' => isDark ? ReviewHudColors.red : AppColors.error,
    'adjust' => isDark ? ReviewHudColors.amber : AppColors.warning,
    'release' => isDark ? ReviewHudColors.emerald : AppColors.success,
    _ => isDark ? ReviewHudColors.cyan : AppColors.primary,
  };

  @override
  Widget build(BuildContext context) {
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? ReviewHudColors.text : AppColors.textPrimary;
    final textSecondary = isDark
        ? ReviewHudColors.textSecondary
        : AppColors.textSecondary;
    final dividerColor = isDark ? ReviewHudColors.border : AppColors.border;
    final roleColor = accountRoleHudColor(widget.account.role);

    final content = SingleChildScrollView(
      padding: EdgeInsets.all(widget.embedded ? AppSpacing.lg : AppSpacing.xl2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (isDark) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: roleColor.withValues(alpha: 0.5)),
                  ),
                  child: Icon(
                    accountRoleIcon(widget.account),
                    size: 18,
                    color: roleColor,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  AccountStrings.history,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: textPrimary,
                    fontSize: isDark ? 16 : null,
                  ),
                ),
              ),
              IconButton(
                tooltip: AccountStrings.close,
                onPressed: widget.onClose ?? () => Navigator.pop(context),
                icon: Icon(
                  Icons.close_rounded,
                  color: isDark ? ReviewHudColors.textSecondary : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: isDark ? const EdgeInsets.all(12) : EdgeInsets.zero,
            decoration: isDark
                ? BoxDecoration(
                    color: ReviewHudColors.surfaceSubtle.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: ReviewHudColors.border),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.account.name,
                  style: AppTextStyles.headingSmall.copyWith(
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  widget.account.id,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 11.5,
                    color: textSecondary,
                  ),
                ),
                if (widget.account.email != null) ...[
                  const SizedBox(height: 4),
                  SelectableText(
                    widget.account.email!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: textPrimary,
                    ),
                  ),
                ],
                if (widget.account.phone != null)
                  SelectableText(
                    widget.account.phone!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: textPrimary,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                AccountStatus(account: widget.account),
                if (widget.account.activeOrders > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      AccountStrings.activeOrders(widget.account.activeOrders),
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? ReviewHudColors.amber
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (widget.account.controllable)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (!widget.account.disabled)
                  OutlinedButton.icon(
                    onPressed: () => _decide('disable'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark
                          ? ReviewHudColors.red
                          : AppColors.error,
                      side: BorderSide(
                        color: isDark
                            ? ReviewHudColors.red.withValues(alpha: 0.65)
                            : AppColors.error,
                      ),
                    ),
                    icon: const Icon(Icons.lock_outline_rounded),
                    label: Text(AccountStrings.action('disable')),
                  ),
                if (widget.account.disabled && widget.isAdmin) ...[
                  OutlinedButton(
                    onPressed: () => _decide('adjust'),
                    child: Text(AccountStrings.action('adjust')),
                  ),
                  FilledButton(
                    onPressed: () => _decide('release'),
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? ReviewHudColors.emerald
                          : AppColors.primary,
                      foregroundColor: isDark
                          ? ReviewHudColors.bgBase
                          : Colors.white,
                    ),
                    child: Text(AccountStrings.action('release')),
                  ),
                ],
              ],
            )
          else
            Text(
              AccountStrings.staffReadOnly,
              style: AppTextStyles.bodySmall.copyWith(color: textSecondary),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Divider(height: 1, color: dividerColor),
          ),
          for (final event in _events)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Container(
                padding: isDark
                    ? const EdgeInsets.all(12)
                    : const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: isDark
                    ? BoxDecoration(
                        color: ReviewHudColors.surfaceSubtle.withValues(
                          alpha: 0.85,
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: ReviewHudColors.border),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _actionColor(event.action, isDark),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AccountStrings.action(event.action),
                            style: AppTextStyles.labelLarge.copyWith(
                              color: isDark
                                  ? _actionColor(event.action, true)
                                  : textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AccountUi.date(event.createdAt)} · ${event.actorName ?? ''} · ${AccountStrings.role(event.actorRole)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: textSecondary,
                      ),
                    ),
                    if (event.action != 'release')
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          AccountUi.until(event.disabledUntil),
                          style: AppTextStyles.labelMedium.copyWith(
                            color: isDark ? ReviewHudColors.amber : textPrimary,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    SelectableText(
                      event.reason,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: textPrimary,
                      ),
                    ),
                    if (event.riskReportId != null || event.ticketId != null)
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          if (event.riskReportId != null)
                            TextButton(
                              onPressed: () => _openCase(event, true),
                              child: const Text(AccountStrings.viewIncident),
                            ),
                          if (event.ticketId != null)
                            TextButton(
                              onPressed: () => _openCase(event, false),
                              child: const Text(AccountStrings.viewTicket),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          if (_loading)
            LinearProgressIndicator(
              color: isDark ? ReviewHudColors.cyan : AppColors.accent,
            )
          else if (_failed)
            Column(
              children: [
                Text(
                  AccountStrings.error,
                  style: AppTextStyles.bodyMedium.copyWith(color: textPrimary),
                ),
                OutlinedButton(
                  onPressed: _load,
                  child: const Text(AccountStrings.retry),
                ),
              ],
            )
          else if (_events.isEmpty)
            Text(
              AccountStrings.historyEmpty,
              style: AppTextStyles.bodyMedium.copyWith(color: textSecondary),
            )
          else if (_hasMore)
            OutlinedButton(
              onPressed: _load,
              child: const Text(AccountStrings.more),
            ),
        ],
      ),
    );

    if (widget.embedded) {
      return widget.darkHud
          ? Theme(data: reviewHudThemeData(Theme.of(context)), child: content)
          : content;
    }
    if (widget.asPanel) {
      return SupportLookupPanel(
        width: 520,
        darkHud: widget.darkHud,
        child: content,
      );
    }
    final dialog = Dialog(
      backgroundColor: isDark
          ? ReviewHudColors.surfaceStrong
          : AppColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: isDark ? BorderRadius.circular(10) : AppRadius.xl,
        side: isDark
            ? const BorderSide(color: ReviewHudColors.borderStrong)
            : BorderSide.none,
      ),
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: content,
      ),
    );
    return widget.darkHud
        ? Theme(data: reviewHudThemeData(Theme.of(context)), child: dialog)
        : dialog;
  }
}
