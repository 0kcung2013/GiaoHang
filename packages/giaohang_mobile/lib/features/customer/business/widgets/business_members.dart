import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_strings.dart';
import 'business_ui.dart';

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
  Widget build(BuildContext context) {
    final members = workspace.members
        .where((member) => member.status != 'revoked')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (workspace.isOwner) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(BusinessText.employees, style: AppTextStyles.headingSmall),
              Text(
                BusinessText.employeeCount(members.length),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (members.isEmpty)
            const BusinessSurface(
              child: BusinessStatePanel(
                message: BusinessText.noMembers,
                icon: Icons.group_outlined,
              ),
            ),
          for (final member in members)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: BusinessSurface(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(member.email, style: AppTextStyles.labelLarge),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: BusinessStatusBadge(
                          label: member.status == 'active'
                              ? BusinessText.active
                              : BusinessText.pending,
                          color: member.status == 'active'
                              ? AppColors.success
                              : AppColors.info,
                        ),
                      ),
                      const Divider(
                        height: AppSpacing.xl2,
                        color: AppColors.border,
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          if (member.status == 'active' &&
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
                              icon: const Icon(
                                Icons.inventory_2_outlined,
                                size: 20,
                              ),
                              label: const Text(BusinessText.orders),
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
            ),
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
                    Text(
                      invitation.businessName ?? BusinessText.title,
                      style: AppTextStyles.headingSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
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
