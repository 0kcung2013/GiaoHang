import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'business_repository.dart';
import 'business_strings.dart';
import 'business_activity_screen.dart';
import 'dialogs/business_invite_dialog.dart';
import 'dialogs/business_revoke_dialog.dart';
import 'widgets/business_members.dart';
import 'widgets/business_ui.dart';
import 'widgets/business_workspace_links.dart';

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
      final confirmed = await showBusinessRevokeDialog(context);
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
  Widget build(BuildContext context) {
    final workspaceAsync = ref.watch(businessWorkspaceProvider);
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: businessAppBar(
        workspaceAsync.valueOrNull?.isOwner == true
            ? BusinessText.manageEmployees
            : BusinessText.title,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async {
                ref.invalidate(businessWorkspaceProvider);
                await ref.read(businessWorkspaceProvider.future);
              },
              child: workspaceAsync.when(
                loading: () => const Center(child: BusinessLoading()),
                error: (_, _) => BusinessStatePanel(
                  message: BusinessText.loadError,
                  onRetry: () => ref.invalidate(businessWorkspaceProvider),
                ),
                data: (workspace) => ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (workspace.isOwner) ...[
                      FilledButton.icon(
                        style: businessPrimaryButtonStyle(),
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
                      const SizedBox(height: AppSpacing.xl2),
                    ],
                    if (busy) const BusinessLoading(),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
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
                      const SizedBox(height: AppSpacing.xl2),
                      Text(
                        BusinessText.management,
                        style: AppTextStyles.headingSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      BusinessWorkspaceLinks(
                        workspace: workspace,
                        onOpen: open,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
