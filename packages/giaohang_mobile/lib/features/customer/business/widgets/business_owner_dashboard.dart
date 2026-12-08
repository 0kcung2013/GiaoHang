import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../../screens/dashboard/dashboard_strings.dart';
import '../business_activity_screen.dart';
import '../business_overview_providers.dart';
import '../business_repository.dart';
import '../business_strings.dart';
import '../business_workspace_screen.dart';
import '../models/business_overview.dart';
import 'business_attention_card.dart';
import 'business_employee_widgets.dart';
import 'business_overview_hero.dart';
import 'business_ui.dart';
import 'business_week_chart.dart';
import 'business_workspace_links.dart';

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
    final ownerId = workspace.ownerId!;
    final today = businessToday();
    final query = (ownerId: ownerId, day: today);
    final count = ref.watch(businessDashboardOrderCountProvider(query));
    final overview = ref.watch(businessOverviewProvider(ownerId));
    final wallet = ref.watch(businessWalletSummaryProvider);
    final stats = overview.valueOrNull;
    final employees =
        workspace.members
            .where(
              (member) => member.status == 'active' && member.memberId != null,
            )
            .toList()
          ..sort(
            (a, b) => (stats?.byCreator[b.memberId]?.month ?? 0).compareTo(
              stats?.byCreator[a.memberId]?.month ?? 0,
            ),
          );
    final pendingInvites = workspace.members
        .where((member) => member.status == 'pending')
        .length;

    void refresh() {
      ref.invalidate(businessDashboardOrderCountProvider(query));
      ref.invalidate(businessOverviewProvider(ownerId));
      ref.invalidate(businessWalletSummaryProvider);
    }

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

    final lowWallet =
        (wallet.valueOrNull?.availableBalance ??
            BusinessOverview.lowWalletThreshold) <
        BusinessOverview.lowWalletThreshold;
    final attention = [
      if (pendingInvites > 0)
        BusinessAttentionItem(
          icon: Icons.mark_email_unread_outlined,
          message: BusinessText.pendingInvitations(pendingInvites),
          onTap: () => open(const BusinessWorkspaceScreen()),
        ),
      if ((stats?.cancelledToday ?? 0) > 0)
        BusinessAttentionItem(
          icon: Icons.cancel_outlined,
          message: BusinessText.cancelledToday(stats!.cancelledToday),
          onTap: () => openOrders(todayOnly: true),
        ),
      if (lowWallet)
        BusinessAttentionItem(
          icon: Icons.account_balance_wallet_outlined,
          message: BusinessText.lowWallet,
          onTap: () => open(businessWalletScreen()),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessOverviewHero(
          todayCount: count,
          overview: overview,
          wallet: wallet,
          onOpenToday: () => openOrders(todayOnly: true),
          onRefresh: refresh,
          onOpenWallet: () => open(businessWalletScreen()),
        ),
        if (attention.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl2),
          BusinessAttentionCard(items: attention),
        ],
        const SizedBox(height: AppSpacing.xl2),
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
              for (final employee in employees.take(3)) ...[
                BusinessEmployeeTile(
                  email: employee.email,
                  today: stats == null
                      ? null
                      : stats.byCreator[employee.memberId]?.today ?? 0,
                  month: stats == null
                      ? null
                      : stats.byCreator[employee.memberId]?.month ?? 0,
                  onTap: () => openOrders(actorId: employee.memberId),
                ),
                const Divider(height: 1, color: AppColors.border),
              ],
              BusinessNavigationTile(
                title: BusinessText.manageEmployees,
                icon: Icons.group_outlined,
                art: BusinessRoomArt.people,
                subtitle: BusinessText.activeCount(employees.length),
                onTap: () => open(const BusinessWorkspaceScreen()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl2),
        if (stats != null) ...[
          BusinessWeekChart(week: stats.week, today: today),
          if (stats.truncated)
            const BusinessOverviewNotice(message: BusinessText.truncatedNotice),
          const SizedBox(height: AppSpacing.xl2),
        ] else if (overview.hasError) ...[
          const BusinessOverviewNotice(message: BusinessText.loadError),
          const SizedBox(height: AppSpacing.xl2),
        ],
        Text(BusinessText.shortcuts, style: AppTextStyles.headingMedium),
        const SizedBox(height: AppSpacing.md),
        BusinessWorkspaceLinks(workspace: workspace, onOpen: open),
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
