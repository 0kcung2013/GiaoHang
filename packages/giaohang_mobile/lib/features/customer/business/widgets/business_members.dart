import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../business_strings.dart';

class BusinessMembers extends StatelessWidget {
  const BusinessMembers({
    super.key,
    required this.workspace,
    required this.busy,
    required this.onAction,
    this.onOpenOrders,
  });
  final BusinessWorkspace workspace;
  final bool busy;
  final void Function(String, String) onAction;
  final ValueChanged<String>? onOpenOrders;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (workspace.isOwner) ...[
        Text(BusinessText.employees, style: AppTextStyles.headingSmall),
        if (!workspace.members.any((member) => member.status != 'revoked'))
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(BusinessText.noMembers),
          ),
        for (final member in workspace.members.where(
          (m) => m.status != 'revoked',
        ))
          Card(
            color: AppColors.bgCard,
            elevation: 0,
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.email, style: AppTextStyles.labelMedium),
                  Text(
                    member.status == 'active'
                        ? BusinessText.active
                        : BusinessText.pending,
                    style: AppTextStyles.bodySmall,
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      if (member.status == 'active' &&
                          member.memberId != null &&
                          onOpenOrders != null)
                        TextButton(
                          onPressed: () => onOpenOrders!(member.memberId!),
                          child: const Text(BusinessText.orders),
                        ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => onAction('revoke', member.id),
                        child: const Text(BusinessText.revoke),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
      if (!workspace.isOwner && workspace.isBusiness)
        Text(BusinessText.memberHint, style: AppTextStyles.bodyMedium),
      if (!workspace.isBusiness && workspace.invitations.isEmpty)
        const Text(BusinessText.noInvitations),
      for (final invitation in workspace.invitations)
        Card(
          color: AppColors.bgCard,
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invitation.businessName ?? BusinessText.title,
                  style: AppTextStyles.headingSmall,
                ),
                const Text(BusinessText.memberHint),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => onAction('decline', invitation.id),
                      child: const Text(BusinessText.decline),
                    ),
                    FilledButton(
                      onPressed: busy || workspace.isBusiness
                          ? null
                          : () => onAction('accept', invitation.id),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text(BusinessText.accept),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
