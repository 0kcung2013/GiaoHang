import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';
import 'business_repository.dart';
import 'business_strings.dart';
import 'business_activity_screen.dart';
import 'dialogs/business_invite_dialog.dart';
import 'widgets/business_members.dart';
import '../screens/account/widgets/customer_wallet_card.dart';

class BusinessWorkspaceScreen extends ConsumerStatefulWidget {
  const BusinessWorkspaceScreen({super.key});
  @override
  ConsumerState<BusinessWorkspaceScreen> createState() =>
      _BusinessWorkspaceScreenState();
}

class _BusinessWorkspaceScreenState
    extends ConsumerState<BusinessWorkspaceScreen> {
  bool busy = false;
  String? error;
  Future<void> act(String action, {String? id, String? email}) async {
    if (busy) return;
    if (action == 'revoke') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(BusinessText.revoke),
          content: const Text(BusinessText.revokeHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(BusinessText.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(BusinessText.revoke),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(businessRepositoryProvider)
          .membership(action, email: email, id: id);
      ref.invalidate(businessWorkspaceProvider);
    } catch (_) {
      if (mounted) setState(() => error = BusinessText.actionError);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void open(Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bgLight,
    appBar: AppBar(
      title: const Text(BusinessText.title),
      backgroundColor: AppColors.bgLight,
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(businessWorkspaceProvider);
            await ref.read(businessWorkspaceProvider.future);
          },
          child: ref
              .watch(businessWorkspaceProvider)
              .when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(businessWorkspaceProvider),
                    child: const Text(BusinessText.loadError),
                  ),
                ),
                data: (workspace) => ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (workspace.isBusiness)
                      Text(
                        workspace.businessName ?? BusinessText.title,
                        style: AppTextStyles.headingLarge,
                      ),
                    if (workspace.isOwner) ...[
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: busy
                            ? null
                            : () async {
                                final email = await showBusinessInviteDialog(
                                  context,
                                );
                                if (email != null && mounted) {
                                  await act('invite', email: email);
                                }
                              },
                        icon: const Icon(Icons.person_add_alt_rounded),
                        label: const Text(BusinessText.invite),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    if (busy)
                      const LinearProgressIndicator(color: AppColors.accent),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Text(
                          error!,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    BusinessMembers(
                      workspace: workspace,
                      busy: busy,
                      onAction: (action, id) => act(action, id: id),
                      onOpenOrders: (id) => open(
                        BusinessActivityScreen(
                          workspace: workspace,
                          kind: 'orders',
                          title: BusinessText.orders,
                          initialActorId: id,
                        ),
                      ),
                    ),
                    if (workspace.isOwner) ...[
                      const SizedBox(height: AppSpacing.lg),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: AppColors.accent,
                        ),
                        title: const Text(BusinessText.mainWallet),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => open(
                          Scaffold(
                            backgroundColor: AppColors.bgLight,
                            appBar: AppBar(
                              title: const Text(BusinessText.mainWallet),
                            ),
                            body: const SingleChildScrollView(
                              padding: EdgeInsets.all(AppSpacing.screenH),
                              child: CustomerWalletCard(),
                            ),
                          ),
                        ),
                      ),
                      for (final entry in [
                        (
                          'orders',
                          BusinessText.orders,
                          Icons.inventory_2_outlined,
                        ),
                        (
                          'transactions',
                          BusinessText.transactions,
                          Icons.account_balance_wallet_outlined,
                        ),
                        ('audit', BusinessText.audit, Icons.history_rounded),
                      ])
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(entry.$3, color: AppColors.accent),
                          title: Text(
                            entry.$2,
                            style: AppTextStyles.labelMedium,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => open(
                            BusinessActivityScreen(
                              workspace: workspace,
                              kind: entry.$1,
                              title: entry.$2,
                            ),
                          ),
                        ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.summarize_outlined,
                          color: AppColors.accent,
                        ),
                        title: const Text(BusinessReportStrings.title),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => open(
                          BusinessReportScreen(customerId: workspace.ownerId!),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
        ),
      ),
    ),
  );
}
