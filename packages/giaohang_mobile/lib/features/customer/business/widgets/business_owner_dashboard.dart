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
import 'business_ui.dart';
import 'business_today_orders_card.dart';

final businessDashboardOrderCountProvider = FutureProvider.autoDispose
    .family<int, ({String ownerId, DateTime day})>((ref, query) {
      final (:ownerId, :day) = query;
      return ref
          .watch(businessRepositoryProvider)
          .orderCount(
            ownerId: ownerId,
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
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(businessWorkspaceProvider)
      .when(
        loading: () => const BusinessLoading(),
        error: (_, _) => BusinessStatePanel(
          message: BusinessText.loadError,
          onRetry: () => ref.invalidate(businessWorkspaceProvider),
        ),
        data: (workspace) => !workspace.isOwner || workspace.ownerId != ownerId
            ? BusinessStatePanel(
                message: BusinessText.loadError,
                onRetry: () => ref.invalidate(businessWorkspaceProvider),
              )
            : _BusinessOverview(workspace: workspace),
      );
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
    final count = ref.watch(businessDashboardOrderCountProvider(query));
    final employees = workspace.members
        .where((member) => member.status == 'active' && member.memberId != null)
        .take(3)
        .toList();

    void refresh() =>
        ref.invalidate(businessDashboardOrderCountProvider(query));

    Future<void> open(Widget screen) async {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => screen));
      if (context.mounted) {
        refresh();
        ref.invalidate(businessWorkspaceProvider);
      }
    }

    void openOrders({String? actorId, bool todayOnly = false}) => open(
      BusinessActivityScreen(
        workspace: workspace,
        kind: 'orders',
        title: todayOnly ? BusinessText.todayOrders : BusinessText.orders,
        initialActorId: actorId,
        todayOnly: todayOnly,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(BusinessText.employeeActivity, style: AppTextStyles.headingMedium),
        const SizedBox(height: AppSpacing.md),
        BusinessSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (employees.isEmpty)
                const BusinessStatePanel(
                  message: BusinessText.noActiveEmployees,
                  icon: Icons.group_outlined,
                ),
              for (final employee in employees) ...[
                BusinessNavigationTile(
                  title: employee.email,
                  icon: Icons.person_outline_rounded,
                  onTap: () => openOrders(actorId: employee.memberId),
                ),
                const Divider(height: 1, color: AppColors.border),
              ],
              BusinessNavigationTile(
                title: BusinessText.manageEmployees,
                icon: Icons.group_outlined,
                onTap: () => open(const BusinessWorkspaceScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl2),
        BusinessTodayOrdersCard(
          count: count,
          onOpen: () => openOrders(todayOnly: true),
          onRefresh: refresh,
        ),
        const SizedBox(height: AppSpacing.lg),
        BusinessSurface(
          child: Column(
            children: [
              BusinessNavigationTile(
                title: BusinessText.orders,
                icon: Icons.inventory_2_outlined,
                onTap: openOrders,
              ),
              const Divider(height: 1, color: AppColors.border),
              BusinessNavigationTile(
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
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl2),
        FilledButton.icon(
          onPressed: () async {
            await context.push('/customer/create-order');
            if (context.mounted) refresh();
          },
          style: businessPrimaryButtonStyle(),
          icon: const Icon(Icons.add_rounded),
          label: const Text(DashboardStrings.createDelivery),
        ),
      ],
    );
  }
}
