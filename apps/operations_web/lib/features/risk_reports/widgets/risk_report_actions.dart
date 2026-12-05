import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';

class RiskReportActionBar extends StatelessWidget {
  const RiskReportActionBar({
    required this.assignedToMe,
    required this.unassigned,
    required this.submitting,
    required this.transitions,
    required this.status,
    required this.onAssign,
    required this.onTransition,
    this.statusLocked = false,
    this.secondary = false,
    this.canTakeOver = false,
    this.onTakeOver,
    super.key,
  });

  final bool assignedToMe;
  final bool unassigned;
  final bool submitting;
  final List<RiskStatus> transitions;
  final RiskStatus status;
  final VoidCallback onAssign;
  final ValueChanged<RiskStatus> onTransition;
  final bool statusLocked;
  final bool secondary;
  final bool canTakeOver;
  final VoidCallback? onTakeOver;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTransition = assignedToMe && transitions.isNotEmpty
        ? transitions.first
        : null;
    final secondaryTransitions = assignedToMe && transitions.length > 1
        ? transitions.skip(1).toList()
        : const <RiskStatus>[];
    ButtonStyle actionStyle({Color? darkAccent}) => FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      backgroundColor: secondary
          ? (isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgCard)
          : (isDark ? darkAccent ?? ReviewHudColors.cyan : AppColors.accent),
      foregroundColor: secondary
          ? (isDark ? ReviewHudColors.textSecondary : AppColors.textPrimary)
          : (isDark ? const Color(0xFF03101E) : AppColors.textOnDark),
      side: secondary
          ? BorderSide(
              color: isDark ? ReviewHudColors.border : AppColors.border,
            )
          : null,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceStrong : AppColors.bgCard,
        border: Border(
          top: BorderSide(
            color: isDark ? ReviewHudColors.border : AppColors.border,
          ),
        ),
        boxShadow: isDark ? null : AppShadow.subtle,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final compactMenu = constraints.maxWidth < 440;
          final controls = Row(
            mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (!assignedToMe && unassigned)
                Flexible(
                  fit: compact ? FlexFit.tight : FlexFit.loose,
                  child: FilledButton.icon(
                    onPressed: submitting ? null : onAssign,
                    style: actionStyle(),
                    icon: const Icon(Icons.person_add_alt_rounded),
                    label: const Text(RiskReportStrings.takeOwnership),
                  ),
                )
              else if (!assignedToMe && !unassigned && canTakeOver)
                Flexible(
                  fit: compact ? FlexFit.tight : FlexFit.loose,
                  child: FilledButton.icon(
                    key: const Key('takeover-risk-report-button'),
                    onPressed: submitting ? null : onTakeOver,
                    style: actionStyle(),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Admin tiếp quản'),
                  ),
                )
              else if (!assignedToMe && !unassigned)
                Flexible(
                  fit: compact ? FlexFit.tight : FlexFit.loose,
                  child: OutlinedButton.icon(
                    onPressed: null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.lock_person_outlined),
                    label: const Text(RiskReportStrings.assignedToOther),
                  ),
                )
              else if (statusLocked)
                Flexible(
                  fit: compact ? FlexFit.tight : FlexFit.loose,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? ReviewHudColors.amber.withValues(alpha: 0.16)
                          : AppColors.accentLight,
                      borderRadius: AppRadius.md,
                      border: Border.all(
                        color: isDark
                            ? ReviewHudColors.amber.withValues(alpha: 0.65)
                            : AppColors.accent,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_clock_outlined,
                          size: 20,
                          color: isDark
                              ? ReviewHudColors.amber
                              : AppColors.accent,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            RiskReportStrings.returnStatusLocked,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: isDark
                                  ? ReviewHudColors.text
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (primaryTransition != null) ...[
                Flexible(
                  fit: compact ? FlexFit.tight : FlexFit.loose,
                  child: FilledButton.icon(
                    onPressed: submitting
                        ? null
                        : () => onTransition(primaryTransition),
                    style: actionStyle(
                      darkAccent: primaryTransition == RiskStatus.resolved
                          ? ReviewHudColors.emerald
                          : null,
                    ),
                    icon: Icon(RiskReportUi.statusIcon(primaryTransition)),
                    label: Text(
                      primaryTransition == RiskStatus.resolved
                          ? RiskReportStrings.finishIncident
                          : status.isClosed
                          ? RiskReportStrings.reopenIncident
                          : RiskReportStrings.startInvestigation,
                    ),
                  ),
                ),
                if (secondaryTransitions.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _MoreStatusMenu(
                    transitions: secondaryTransitions,
                    enabled: !submitting,
                    compact: compactMenu,
                    onSelected: onTransition,
                  ),
                ],
              ],
            ],
          );

          if (compact) return controls;
          return Row(
            children: [
              Expanded(
                child: _FooterStatusHint(
                  status: status,
                  assignedToMe: assignedToMe,
                  unassigned: unassigned,
                  statusLocked: statusLocked,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              controls,
            ],
          );
        },
      ),
    );
  }
}

class _FooterStatusHint extends StatelessWidget {
  const _FooterStatusHint({
    required this.status,
    required this.assignedToMe,
    required this.unassigned,
    required this.statusLocked,
  });

  final RiskStatus status;
  final bool assignedToMe;
  final bool unassigned;
  final bool statusLocked;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (icon, text, color) = statusLocked
        ? (
            Icons.schedule_rounded,
            'Đang chờ hoàn tất bàn giao / hoàn hàng trước khi đóng sự cố',
            isDark ? ReviewHudColors.amber : AppColors.warning,
          )
        : status.isClosed
        ? (
            Icons.verified_outlined,
            'Hồ sơ sự cố đã được kết thúc',
            isDark ? ReviewHudColors.emerald : AppColors.success,
          )
        : unassigned
        ? (
            Icons.info_outline_rounded,
            'Hồ sơ chưa tiếp nhận · Nhận xử lý hoặc chọn quyết định trực tiếp',
            isDark ? ReviewHudColors.textSecondary : AppColors.textSecondary,
          )
        : assignedToMe
        ? (
            Icons.task_alt_rounded,
            'Bạn đang phụ trách · Đóng hồ sơ sau khi xử lý xong',
            isDark ? ReviewHudColors.textSecondary : AppColors.textSecondary,
          )
        : (
            Icons.lock_person_outlined,
            RiskReportStrings.assignedToOther,
            isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
          );
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _MoreStatusMenu extends StatelessWidget {
  const _MoreStatusMenu({
    required this.transitions,
    required this.enabled,
    required this.compact,
    required this.onSelected,
  });

  final List<RiskStatus> transitions;
  final bool enabled;
  final bool compact;
  final ValueChanged<RiskStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<RiskStatus>(
      enabled: enabled,
      tooltip: 'Các trạng thái khác',
      color: isDark ? ReviewHudColors.surfaceStrong : null,
      onSelected: onSelected,
      itemBuilder: (context) => transitions
          .map(
            (status) => PopupMenuItem(
              value: status,
              height: 48,
              child: Row(
                children: [
                  Icon(
                    RiskReportUi.statusIcon(status),
                    size: 19,
                    color: RiskReportUi.statusColor(status),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      RiskReportUi.statusLabel(status),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark ? ReviewHudColors.text : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.45,
        duration: AppDuration.fast,
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
            borderRadius: AppRadius.md,
            border: Border.all(
              color: isDark ? ReviewHudColors.border : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: isDark
                    ? ReviewHudColors.textSecondary
                    : AppColors.textSecondary,
              ),
              if (!compact) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Trạng thái khác',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isDark
                        ? ReviewHudColors.text
                        : AppColors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> showRiskResolutionDialog(
  BuildContext context,
  RiskStatus status,
) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ResolutionDialog(status: status),
  );
}

class _ResolutionDialog extends StatefulWidget {
  const _ResolutionDialog({required this.status});
  final RiskStatus status;

  @override
  State<_ResolutionDialog> createState() => _ResolutionDialogState();
}

class _ResolutionDialogState extends State<_ResolutionDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      backgroundColor: isDark ? ReviewHudColors.bgBase : null,
      shape: isDark
          ? RoundedRectangleBorder(
              borderRadius: AppRadius.xl,
              side: const BorderSide(color: ReviewHudColors.borderStrong),
            )
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Kết luận xử lý',
                style: AppTextStyles.headingMedium.copyWith(
                  color: isDark ? ReviewHudColors.text : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('risk-resolution-field'),
                controller: _controller,
                minLines: 3,
                maxLines: 6,
                style: isDark
                    ? AppTextStyles.bodyMedium.copyWith(
                        color: ReviewHudColors.text,
                      )
                    : null,
                decoration: InputDecoration(
                  hintText: widget.status == RiskStatus.dismissed
                      ? 'Lý do xác định không có rủi ro'
                      : 'Biện pháp và kết quả xử lý',
                  errorText: _error,
                  filled: true,
                  fillColor: isDark
                      ? ReviewHudColors.surfaceSubtle
                      : AppColors.bgLight,
                  border: const OutlineInputBorder(borderRadius: AppRadius.md),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: () {
                      if (_controller.text.trim().length < 3) {
                        setState(() => _error = 'Vui lòng nhập kết luận.');
                        return;
                      }
                      Navigator.pop(context, _controller.text.trim());
                    },
                    child: const Text('Xác nhận'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
