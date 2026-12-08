import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_strings.dart';
import '../models/business_overview.dart';
import 'business_employee_widgets.dart';
import 'business_ui.dart';

class BusinessMembers extends StatelessWidget {
  const BusinessMembers({
    super.key,
    required this.workspace,
    required this.busy,
    required this.onAction,
    this.onOpenOrders,
    this.stats,
    this.query = '',
  });
  final BusinessWorkspace workspace;
  final bool busy;
  final void Function(String, String) onAction;
  final ValueChanged<String>? onOpenOrders;

  /// Số đơn theo nhân viên, null khi chưa tải được.
  final BusinessOverview? stats;

  /// Từ khóa lọc email nhân viên (chữ thường, đã cắt khoảng trắng).
  final String query;

  @override
  Widget build(BuildContext context) {
    final members = workspace.members
        .where((member) => member.status != 'revoked')
        .toList();
    final matches = members
        .where((member) => member.email.toLowerCase().contains(query))
        .toList();
    final active = matches.where((m) => m.status == 'active').toList();
    final pending = matches.where((m) => m.status != 'active').toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (workspace.isOwner) ...[
          if (members.isEmpty)
            const BusinessSurface(
              child: BusinessStatePanel(
                message: BusinessText.noMembers,
                icon: Icons.group_outlined,
              ),
            )
          else if (matches.isEmpty)
            const BusinessSurface(
              child: BusinessStatePanel(
                message: BusinessText.noSearchResult,
                icon: Icons.search_off_rounded,
              ),
            ),
          if (active.isNotEmpty) ...[
            _SectionTitle(
              BusinessText.activeSection,
              BusinessText.employeeCount(active.length),
            ),
            for (final member in active)
              _MemberCard(
                member: member,
                busy: busy,
                stats: stats,
                onAction: onAction,
                onOpenOrders: onOpenOrders,
              ),
          ],
          if (pending.isNotEmpty) ...[
            if (active.isNotEmpty) const SizedBox(height: AppSpacing.md),
            const _SectionTitle(BusinessText.pendingSection, ''),
            for (final member in pending)
              _MemberCard(
                member: member,
                busy: busy,
                stats: stats,
                onAction: onAction,
                onOpenOrders: onOpenOrders,
              ),
          ],
        ],
        if (!workspace.isOwner && workspace.isBusiness)
          Text(BusinessText.memberHint, style: AppTextStyles.bodyMedium),
        if (!workspace.isBusiness && workspace.invitations.isEmpty)
          const BusinessStatePanel(message: BusinessText.noInvitations),
        for (final invitation in workspace.invitations)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: BusinessSurface(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        BusinessAvatar(
                          email: invitation.businessName ?? BusinessText.title,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            invitation.businessName ?? BusinessText.title,
                            style: AppTextStyles.headingSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      BusinessText.memberHint,
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => onAction('decline', invitation.id),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text(BusinessText.decline),
                        ),
                        FilledButton(
                          onPressed: busy || workspace.isBusiness
                              ? null
                              : () => onAction('accept', invitation.id),
                          style: businessPrimaryButtonStyle(),
                          child: const Text(BusinessText.accept),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.trailing);
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(title, style: AppTextStyles.headingSmall),
        if (trailing.isNotEmpty)
          Text(
            trailing,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
      ],
    ),
  );
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.busy,
    required this.stats,
    required this.onAction,
    required this.onOpenOrders,
  });
  final BusinessMembership member;
  final bool busy;
  final BusinessOverview? stats;
  final void Function(String, String) onAction;
  final ValueChanged<String>? onOpenOrders;

  @override
  Widget build(BuildContext context) {
    final isActive = member.status == 'active';
    final counts = isActive && member.memberId != null
        ? stats?.byCreator[member.memberId]
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: BusinessSurface(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  BusinessAvatar(email: member.email, muted: !isActive),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.email,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: BusinessStatusBadge(
                            label: isActive
                                ? BusinessText.active
                                : BusinessText.pending,
                            color: isActive
                                ? AppColors.success
                                : AppColors.info,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isActive && stats != null) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: BusinessText.today,
                        value: '${counts?.today ?? 0}',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _Stat(
                        label: BusinessText.thisMonth,
                        value: '${counts?.month ?? 0}',
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: AppSpacing.xl2, color: AppColors.border),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (isActive &&
                      member.memberId != null &&
                      onOpenOrders != null)
                    OutlinedButton.icon(
                      onPressed: () => onOpenOrders!(member.memberId!),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: const Size(48, 48),
                        textStyle: AppTextStyles.labelMedium,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.md,
                        ),
                      ),
                      icon: const Icon(Icons.inventory_2_outlined, size: 20),
                      label: const Text(BusinessText.viewOrders),
                    ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => onAction('revoke', member.id),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                      minimumSize: const Size(48, 48),
                      textStyle: AppTextStyles.labelMedium,
                    ),
                    child: const Text(BusinessText.revoke),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.bgLight,
      borderRadius: AppRadius.md,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(value, style: AppTextStyles.headingSmall),
        ],
      ),
    ),
  );
}
