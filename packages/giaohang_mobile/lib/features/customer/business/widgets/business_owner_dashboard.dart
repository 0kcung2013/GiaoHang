import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../../screens/dashboard/dashboard_strings.dart';
import '../business_activity_screen.dart';
import '../business_repository.dart';
import '../business_strings.dart';
import '../business_workspace_screen.dart';
import '../dialogs/business_record_sheet.dart';
import 'business_activity_tile.dart';

final businessDashboardOrdersProvider = FutureProvider.autoDispose
    .family<BusinessActivityPage, ({String ownerId, DateTime day})>((
      ref,
      query,
    ) {
      final (:ownerId, :day) = query;
      return ref
          .watch(businessRepositoryProvider)
          .activity(
            ownerId: ownerId,
            kind: 'orders',
            start: businessReportBoundary(day),
            end: businessReportBoundary(
              DateTime(day.year, day.month, day.day + 1),
            ),
          );
    });

class BusinessOwnerDashboard extends ConsumerWidget {
  const BusinessOwnerDashboard({super.key, required this.ownerId});

  final String ownerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(businessWorkspaceProvider)
        .when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
          error: (_, _) => _DashboardRetry(
            onRetry: () => ref.invalidate(businessWorkspaceProvider),
          ),
          data: (workspace) {
            if (!workspace.isOwner || workspace.ownerId != ownerId) {
              return _DashboardRetry(
                onRetry: () => ref.invalidate(businessWorkspaceProvider),
              );
            }
            return _BusinessOverview(workspace: workspace);
          },
        );
  }
}

class _BusinessOverview extends ConsumerWidget {
  const _BusinessOverview({required this.workspace});

  final BusinessWorkspace workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = (
      ownerId: workspace.ownerId!,
      day: VietnamTime.dateOnly(VietnamTime.now()),
    );
    final orders = ref.watch(businessDashboardOrdersProvider(query));
    final employees = workspace.members
        .where((member) => member.status == 'active' && member.memberId != null)
        .take(3)
        .toList();

    void refreshOrders() =>
        ref.invalidate(businessDashboardOrdersProvider(query));

    Future<void> open(Widget screen) async {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => screen));
      if (context.mounted) refreshOrders();
    }

    void openOrders({String? actorId}) => open(
      BusinessActivityScreen(
        workspace: workspace,
        kind: 'orders',
        title: BusinessText.orders,
        initialActorId: actorId,
        todayOnly: actorId == null,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: AppRadius.xl2,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.textOnDark,
                  size: 26,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    workspace.businessName ?? BusinessText.title,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: AppColors.textOnDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(BusinessText.employeeActivity, style: AppTextStyles.headingMedium),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: AppRadius.lg,
            border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (employees.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    BusinessText.noActiveEmployees,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              for (final employee in employees) ...[
                _DashboardLink(
                  title: employee.email,
                  icon: Icons.person_outline_rounded,
                  onTap: () => openOrders(actorId: employee.memberId),
                ),
                const Divider(height: 1, color: AppColors.border),
              ],
              _DashboardLink(
                title: BusinessText.manageEmployees,
                icon: Icons.group_outlined,
                onTap: () => open(const BusinessWorkspaceScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                BusinessText.todayOrders,
                style: AppTextStyles.headingMedium,
              ),
            ),
            IconButton(
              tooltip: BusinessText.refreshTodayOrders,
              onPressed: orders.isLoading ? null : refreshOrders,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.accent),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        orders.when(
          loading: () => const LinearProgressIndicator(color: AppColors.accent),
          error: (_, _) => _DashboardRetry(onRetry: refreshOrders),
          data: (page) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (page.rows.isEmpty) const Text(BusinessText.noTodayOrders),
              for (final row in page.rows.take(3))
                BusinessActivityTile(
                  row: row,
                  kind: 'orders',
                  onTap: () => showBusinessRecord(context, 'orders', row),
                ),
            ],
          ),
        ),
        _DashboardLink(
          title: BusinessText.orders,
          icon: Icons.inventory_2_outlined,
          onTap: openOrders,
        ),
        _DashboardLink(
          title: BusinessText.transactions,
          icon: Icons.account_balance_wallet_outlined,
          onTap: () => open(
            BusinessActivityScreen(
              workspace: workspace,
              kind: 'transactions',
              title: BusinessText.transactions,
              todayOnly: true,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: () => context.push('/customer/create-order'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.primary,
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(DashboardStrings.createDelivery),
          ),
        ),
      ],
    );
  }
}

class _DashboardLink extends StatelessWidget {
  const _DashboardLink({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.lg,
      child: ListTile(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: AppTextStyles.labelMedium),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _DashboardRetry extends StatelessWidget {
  const _DashboardRetry({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onRetry,
      child: const Text(BusinessText.loadError),
    );
  }
}
