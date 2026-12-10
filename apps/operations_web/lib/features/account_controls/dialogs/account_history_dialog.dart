import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../support/widgets/support_lookup_panel.dart';
import '../../support/widgets/support_work_theme.dart';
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
        return Theme(
          data: isDark
              ? reviewHudThemeData(Theme.of(dialogContext))
              : supportWorkThemeData(Theme.of(dialogContext)),
          child: dialog,
        );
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
    'disable' => isDark ? ReviewHudColors.red : SupportWorkColors.error,
    'adjust' => isDark ? ReviewHudColors.amber : SupportWorkColors.warning,
    'release' => isDark ? ReviewHudColors.emerald : SupportWorkColors.success,
    _ => isDark ? ReviewHudColors.cyan : SupportWorkColors.cyan,
  };

  @override
  Widget build(BuildContext context) {
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? ReviewHudColors.text : SupportWorkColors.text;
    final textSecondary = isDark
        ? ReviewHudColors.textSecondary
        : SupportWorkColors.textSecondary;
    final dividerColor = isDark
        ? ReviewHudColors.border
        : SupportWorkColors.border;
    final roleColor = accountRoleHudColor(widget.account.role);
    final roleLight = accountRoleLightPalette(widget.account.role);

    final content = SingleChildScrollView(
      padding: EdgeInsets.all(widget.embedded ? AppSpacing.lg : AppSpacing.xl2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isDark
                      ? roleColor.withValues(alpha: 0.14)
                      : roleLight.bg,
                  borderRadius: isDark
                      ? BorderRadius.circular(6)
                      : SupportWorkRadius.controlBorder,
                  border: Border.all(
                    color: isDark
                        ? roleColor.withValues(alpha: 0.5)
                        : roleLight.border,
                  ),
                ),
                child: Icon(
                  accountRoleIcon(widget.account),
                  size: 18,
                  color: isDark ? roleColor : roleLight.fg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AccountStrings.history,
                  style: isDark
                      ? AppTextStyles.headingMedium.copyWith(
                          color: textPrimary,
                          fontSize: 16,
                        )
                      : SupportWorkText.sans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                ),
              ),
              IconButton(
                tooltip: AccountStrings.close,
                onPressed: widget.onClose ?? () => Navigator.pop(context),
                icon: Icon(
                  Icons.close_rounded,
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : SupportWorkColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? ReviewHudColors.surfaceSubtle.withValues(alpha: 0.9)
                  : SupportWorkColors.bgPage,
              borderRadius: isDark
                  ? BorderRadius.circular(6)
                  : SupportWorkRadius.controlBorder,
              border: Border.all(
                color: isDark
                    ? ReviewHudColors.border
                    : SupportWorkColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.account.name,
                  style: isDark
                      ? AppTextStyles.headingSmall.copyWith(color: textPrimary)
                      : SupportWorkText.sans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  widget.account.id,
                  style: isDark
                      ? AppTextStyles.mono.copyWith(
                          fontSize: 11.5,
                          color: textSecondary,
                        )
                      : SupportWorkText.mono(
                          fontSize: 11.5,
                          color: textSecondary,
                        ),
                ),
                if (widget.account.email != null) ...[
                  const SizedBox(height: 4),
                  SelectableText(
                    widget.account.email!,
                    style: isDark
                        ? AppTextStyles.bodyMedium.copyWith(color: textPrimary)
                        : SupportWorkText.sans(
                            fontSize: 13,
                            color: textPrimary,
                          ),
                  ),
                ],
                if (widget.account.phone != null)
                  SelectableText(
                    widget.account.phone!,
                    style: isDark
                        ? AppTextStyles.bodyMedium.copyWith(color: textPrimary)
                        : SupportWorkText.mono(
                            fontSize: 12.5,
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
                      style: isDark
                          ? AppTextStyles.labelMedium.copyWith(
                              color: ReviewHudColors.amber,
                            )
                          : SupportWorkText.sans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: SupportWorkColors.warning,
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
                          : SupportWorkColors.error,
                      backgroundColor: isDark
                          ? null
                          : SupportWorkColors.errorSoft,
                      side: BorderSide(
                        color: isDark
                            ? ReviewHudColors.red.withValues(alpha: 0.65)
                            : SupportWorkColors.errorBorder,
                      ),
                    ),
                    icon: const Icon(Icons.lock_outline_rounded, size: 17),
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
                          : SupportWorkColors.success,
                      foregroundColor: isDark
                          ? ReviewHudColors.bgBase
                          : SupportWorkColors.textOnCyan,
                    ),
                    child: Text(AccountStrings.action('release')),
                  ),
                ],
              ],
            )
          else
            Text(
              AccountStrings.staffReadOnly,
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(color: textSecondary)
                  : SupportWorkText.sans(fontSize: 12.5, color: textSecondary),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Divider(height: 1, color: dividerColor),
          ),
          for (final event in _events)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? ReviewHudColors.surfaceSubtle.withValues(alpha: 0.85)
                      : SupportWorkColors.bgPage,
                  borderRadius: isDark
                      ? BorderRadius.circular(6)
                      : SupportWorkRadius.controlBorder,
                  border: Border.all(
                    color: isDark
                        ? ReviewHudColors.border
                        : SupportWorkColors.border,
                  ),
                ),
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
                            style: isDark
                                ? AppTextStyles.labelLarge.copyWith(
                                    color: _actionColor(event.action, true),
                                  )
                                : SupportWorkText.sans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _actionColor(event.action, false),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AccountUi.date(event.createdAt)} · ${event.actorName ?? ''} · ${AccountStrings.role(event.actorRole)}',
                      style: isDark
                          ? AppTextStyles.bodySmall.copyWith(
                              color: textSecondary,
                            )
                          : SupportWorkText.sans(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                    ),
                    if (event.action != 'release')
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          AccountUi.until(event.disabledUntil),
                          style: isDark
                              ? AppTextStyles.labelMedium.copyWith(
                                  color: ReviewHudColors.amber,
                                )
                              : SupportWorkText.mono(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: SupportWorkColors.warning,
                                ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    SelectableText(
                      event.reason,
                      style: isDark
                          ? AppTextStyles.bodyMedium.copyWith(
                              color: textPrimary,
                            )
                          : SupportWorkText.sans(
                              fontSize: 13.5,
                              color: textPrimary,
                              height: 1.45,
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
              minHeight: 2,
              color: isDark ? ReviewHudColors.cyan : SupportWorkColors.cyan,
              backgroundColor: isDark
                  ? ReviewHudColors.surfaceSubtle
                  : SupportWorkColors.cyanSoft,
            )
          else if (_failed)
            Column(
              children: [
                Text(
                  AccountStrings.error,
                  style: isDark
                      ? AppTextStyles.bodyMedium.copyWith(color: textPrimary)
                      : SupportWorkText.sans(
                          fontSize: 13.5,
                          color: SupportWorkColors.error,
                        ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _load,
                  child: const Text(AccountStrings.retry),
                ),
              ],
            )
          else if (_events.isEmpty)
            Text(
              AccountStrings.historyEmpty,
              style: isDark
                  ? AppTextStyles.bodyMedium.copyWith(color: textSecondary)
                  : SupportWorkText.sans(fontSize: 13.5, color: textSecondary),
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
          : SupportWorkColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: isDark
            ? BorderRadius.circular(10)
            : SupportWorkRadius.modalBorder,
        side: BorderSide(
          color: isDark
              ? ReviewHudColors.borderStrong
              : SupportWorkColors.borderStrong,
        ),
      ),
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: content,
      ),
    );
    return Theme(
      data: isDark
          ? reviewHudThemeData(Theme.of(context))
          : supportWorkThemeData(Theme.of(context)),
      child: dialog,
    );
  }
}
