import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/auth_service.dart';
import '../screens/account/providers/customer_account_providers.dart';
import 'business_repository.dart';
import 'business_strings.dart';
import 'widgets/business_members.dart';
import 'widgets/business_ui.dart';

class EmployeeInvitationScreen extends ConsumerStatefulWidget {
  const EmployeeInvitationScreen({super.key});
  @override
  ConsumerState<EmployeeInvitationScreen> createState() =>
      _EmployeeInvitationScreenState();
}

class _EmployeeInvitationScreenState
    extends ConsumerState<EmployeeInvitationScreen> {
  bool busy = false;
  String? error;

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => error = BusinessText.actionError);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> reload() async {
    ref.invalidate(businessWorkspaceProvider);
    final workspace = await ref.read(businessWorkspaceProvider.future);
    if (mounted && workspace.isBusiness) {
      final id = ref.read(customerAccountUserIdProvider);
      if (id != null) refreshCustomerAccount(ref, id);
      context.go('/customer-home');
    }
  }

  Future<void> membership(String action, String id) => run(() async {
    await ref.read(businessRepositoryProvider).membership(action, id: id);
    await reload();
  });

  Future<void> resetChoice() => run(() async {
    await ref.read(businessRepositoryProvider).chooseEmployee(false);
    final id = ref.read(customerAccountUserIdProvider);
    if (id != null) refreshCustomerAccount(ref, id);
    ref.invalidate(businessWorkspaceProvider);
    if (mounted) context.go('/customer-classification');
  });

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(customerAccountProfileProvider);
    final workspace = ref.watch(businessWorkspaceProvider);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bgLight,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: AppColors.bgLight,
          title: Text(
            BusinessText.invitationTitle,
            style: AppTextStyles.headingSmall,
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => context.push('/help'),
              child: const Text(BusinessText.support),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: RefreshIndicator(
                onRefresh: () => run(reload),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  children: [
                    const SizedBox(height: AppSpacing.xl2),
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: AppColors.accentLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_outlined,
                          size: 36,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      workspace.valueOrNull?.invitations.isNotEmpty == true
                          ? BusinessText.invitationReady
                          : BusinessText.waiting,
                      style: AppTextStyles.headingLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      BusinessText.waitingHint,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (profile.valueOrNull != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.lg,
                        ),
                        child: BusinessSurface(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.alternate_email_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: SelectableText(
                                    profile.valueOrNull!.email,
                                    style: AppTextStyles.labelMedium,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    workspace.when(
                      loading: () => const BusinessLoading(),
                      error: (_, _) => BusinessStatePanel(
                        message: BusinessText.loadError,
                        onRetry: () => run(reload),
                      ),
                      data: (value) => BusinessMembers(
                        workspace: value,
                        busy: busy,
                        onAction: membership,
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Text(
                          error!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => run(reload),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: AppColors.primary,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.md,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text(BusinessText.reload),
                    ),
                    if (profile.valueOrNull != null &&
                        profile.valueOrNull!.customerType == null)
                      TextButton(
                        onPressed: busy ? null : resetChoice,
                        child: const Text(BusinessText.chooseAgain),
                      ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => run(() async {
                              await AuthService().signOut();
                              if (context.mounted) context.go('/login');
                            }),
                      child: const Text(BusinessText.signOut),
                    ),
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
