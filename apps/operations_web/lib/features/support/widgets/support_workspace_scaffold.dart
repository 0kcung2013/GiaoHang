import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/support_ticket_strings.dart';
import 'support_ops_style.dart';
import 'support_workspace_theme.dart';
import '../notifications/support_request_alerts_host.dart';
import '../notifications/support_request_bell.dart';
import '../../support_reviews/support_review_labels.dart';
import '../../system_announcements/system_announcement_strings.dart';
import '../../../core/widgets/admin_workspace_scope.dart';
import '../../returns/constants/support_returns_strings.dart';

abstract final class _NavigationColors {
  static const background = Color(0xFF0B1120);
  static const border = Color(0xFF1E293B);
  static const selected = Color(0xFF17253D);
  static const accent = Color(0xFF38BDF8);
  static const text = Color(0xFFCBD5E1);
  static const textMuted = Color(0xFF7B8FA8);
}

enum SupportWorkspaceSection {
  overview,
  risks,
  returns,
  orders,
  tickets,
  reviews,
  monitoring,
  transactions,
  accounts,
  announcements,
}

class SupportWorkspaceScaffold extends StatelessWidget {
  const SupportWorkspaceScaffold({
    required this.activeSection,
    required this.body,
    super.key,
  });
  final SupportWorkspaceSection activeSection;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    if (AdminWorkspaceScope.contains(context)) return body;
    return Theme(
      data: supportWorkspaceTheme(context),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 960;
        return Scaffold(
          backgroundColor: SupportOpsColors.workspaceBg,
          appBar: desktop
              ? null
              : AppBar(
                  toolbarHeight: 60,
                  foregroundColor: _NavigationColors.text,
                  titleSpacing: AppSpacing.screenH,
                  title: const _WorkspaceBrand(),
                  backgroundColor: _NavigationColors.background,
                  surfaceTintColor: _NavigationColors.background,
                  scrolledUnderElevation: 0,
                  shape: const Border(
                    bottom: BorderSide(color: _NavigationColors.border),
                  ),
                  actions: [
                    const SupportRequestBell(
                      foregroundColor: _NavigationColors.accent,
                    ),
                    IconButton(
                      tooltip: SupportTicketStrings.signOut,
                      onPressed: () => _signOut(context),
                      icon: const Icon(Icons.logout_rounded),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ),
          body: desktop
              ? Row(
                  children: [
                    _DesktopNavigation(activeSection: activeSection),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar: desktop
              ? null
              : SafeArea(
                  top: false,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: _NavigationColors.background,
                      border: Border(
                        top: BorderSide(color: _NavigationColors.border),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final section in const [
                              SupportWorkspaceSection.overview,
                              SupportWorkspaceSection.tickets,
                              SupportWorkspaceSection.orders,
                              SupportWorkspaceSection.risks,
                              SupportWorkspaceSection.returns,
                              SupportWorkspaceSection.reviews,
                              SupportWorkspaceSection.monitoring,
                              SupportWorkspaceSection.transactions,
                              SupportWorkspaceSection.accounts,
                              SupportWorkspaceSection.announcements,
                            ])
                              SizedBox(
                                width:
                                    112 *
                                    MediaQuery.textScalerOf(
                                      context,
                                    ).scale(1).clamp(1, 1.6),
                                child: _WorkspaceDestination(
                                  section: section,
                                  selected: activeSection == section,
                                  compact: true,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    ),
  );
  }
}

class _DesktopNavigation extends StatelessWidget {
  const _DesktopNavigation({required this.activeSection});
  final SupportWorkspaceSection activeSection;

  @override
  Widget build(BuildContext context) => Container(
    width: 224,
    decoration: const BoxDecoration(
      color: _NavigationColors.background,
      border: Border(right: BorderSide(color: _NavigationColors.border)),
    ),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.xl),
              child: Row(
                children: [
                  Expanded(child: _WorkspaceBrand()),
                  SupportRequestBell(foregroundColor: _NavigationColors.accent),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final section in const [
                      SupportWorkspaceSection.overview,
                      SupportWorkspaceSection.tickets,
                      SupportWorkspaceSection.risks,
                      SupportWorkspaceSection.returns,
                      SupportWorkspaceSection.reviews,
                      SupportWorkspaceSection.monitoring,
                      SupportWorkspaceSection.announcements,
                    ]) ...[
                      _WorkspaceDestination(
                        section: section,
                        selected: activeSection == section,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.xs,
                      ),
                      child: Text(
                        SupportTicketStrings.lookupGroup.toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: _NavigationColors.textMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    for (final section in const [
                      SupportWorkspaceSection.orders,
                      SupportWorkspaceSection.transactions,
                      SupportWorkspaceSection.accounts,
                    ]) ...[
                      _WorkspaceDestination(
                        section: section,
                        selected: activeSection == section,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _signOut(context),
              style: TextButton.styleFrom(
                foregroundColor: _NavigationColors.text,
                minimumSize: const Size(48, 48),
                alignment: Alignment.centerLeft,
                textStyle: AppTextStyles.labelMedium,
              ),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text(SupportTicketStrings.signOut),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WorkspaceBrand extends StatelessWidget {
  const _WorkspaceBrand();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(
          color: _NavigationColors.accent,
          borderRadius: AppRadius.sm,
        ),
        child: const Icon(
          Icons.headset_mic_rounded,
          color: _NavigationColors.background,
          size: 18,
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'CSKH',
          style: AppTextStyles.headingSmall.copyWith(
            color: _NavigationColors.text,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _WorkspaceDestination extends StatelessWidget {
  const _WorkspaceDestination({
    required this.section,
    required this.selected,
    this.compact = false,
  });
  final SupportWorkspaceSection section;
  final bool selected;
  final bool compact;

  String get label => switch (section) {
    SupportWorkspaceSection.overview => SupportTicketStrings.overview,
    SupportWorkspaceSection.risks => SupportTicketStrings.riskQueue,
    SupportWorkspaceSection.returns => SupportReturnsStrings.title,
    SupportWorkspaceSection.orders => SupportTicketStrings.ordersQueue,
    SupportWorkspaceSection.tickets => SupportTicketStrings.workTitle,
    SupportWorkspaceSection.reviews => reviewTitle,
    SupportWorkspaceSection.monitoring => SupportTicketStrings.monitoring,
    SupportWorkspaceSection.accounts => SupportTicketStrings.accounts,
    SupportWorkspaceSection.transactions => SupportTicketStrings.transactions,
    SupportWorkspaceSection.announcements => SystemAnnouncementStrings.title,
  };
  IconData get icon => switch (section) {
    SupportWorkspaceSection.overview => Icons.dashboard_outlined,
    SupportWorkspaceSection.risks => Icons.shield_outlined,
    SupportWorkspaceSection.returns => Icons.assignment_return_outlined,
    SupportWorkspaceSection.orders => Icons.inventory_2_outlined,
    SupportWorkspaceSection.tickets => Icons.inbox_outlined,
    SupportWorkspaceSection.reviews => Icons.star_outline_rounded,
    SupportWorkspaceSection.monitoring => Icons.radar_rounded,
    SupportWorkspaceSection.accounts => Icons.people_alt_outlined,
    SupportWorkspaceSection.transactions =>
      Icons.account_balance_wallet_outlined,
    SupportWorkspaceSection.announcements => Icons.campaign_outlined,
  };
  String get route => switch (section) {
    SupportWorkspaceSection.overview => '/support-overview',
    SupportWorkspaceSection.risks => '/support-risk',
    SupportWorkspaceSection.returns => '/support-returns',
    SupportWorkspaceSection.orders => '/support-orders',
    SupportWorkspaceSection.tickets => '/support-home',
    SupportWorkspaceSection.reviews => '/support-reviews',
    SupportWorkspaceSection.monitoring => '/support-monitoring',
    SupportWorkspaceSection.accounts => '/support-accounts',
    SupportWorkspaceSection.transactions => '/support-transactions',
    SupportWorkspaceSection.announcements => '/support-announcements',
  };

  @override
  Widget build(BuildContext context) {
    final alerts = SupportRequestAlertsScope.maybeOf(context);
    final badgeCount = switch (section) {
      SupportWorkspaceSection.tickets => alerts?.unreadWorkTicketCount ?? 0,
      SupportWorkspaceSection.risks => alerts?.unreadRiskCount ?? 0,
      SupportWorkspaceSection.monitoring => alerts?.unreadMonitoringCount ?? 0,
      SupportWorkspaceSection.returns => alerts?.pendingReturnCount ?? 0,
      SupportWorkspaceSection.reviews => alerts?.pendingReviewCount ?? 0,
      _ => 0,
    };
    final badgeColor = switch (section) {
      SupportWorkspaceSection.risks ||
      SupportWorkspaceSection.monitoring => AppColors.error,
      SupportWorkspaceSection.returns ||
      SupportWorkspaceSection.reviews => const Color(0xFFD97706),
      _ => const Color(0xFF0EA5E9),
    };
    final textColor = selected
        ? _NavigationColors.accent
        : _NavigationColors.text;
    final baseSymbol = Icon(
      icon,
      size: 20,
      color: selected ? _NavigationColors.accent : _NavigationColors.text,
    );
    final symbol = compact && badgeCount > 0
        ? Badge.count(
            count: badgeCount,
            backgroundColor: badgeColor,
            textColor: AppColors.textOnDark,
            child: baseSymbol,
          )
        : baseSymbol;
    final text = Text(
      label,
      textAlign: compact ? TextAlign.center : TextAlign.start,
      style: AppTextStyles.labelMedium.copyWith(
        color: textColor,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: badgeCount > 0 ? '$label ($badgeCount)' : label,
      child: Material(
        color: selected ? _NavigationColors.selected : Colors.transparent,
        borderRadius: AppRadius.md,
        child: InkWell(
          onTap: () => context.go(route),
          hoverColor: _NavigationColors.border,
          focusColor: _NavigationColors.selected,
          borderRadius: AppRadius.md,
          child: Container(
            constraints: const BoxConstraints(minHeight: 42),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpacing.xs : 12,
              vertical: 8,
            ),
            child: compact
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      symbol,
                      const SizedBox(height: AppSpacing.xs),
                      text,
                    ],
                  )
                : Row(
                    children: [
                      symbol,
                      const SizedBox(width: 10),
                      Expanded(child: text),
                      if (badgeCount > 0)
                        Container(
                          key: ValueKey('nav-badge-${section.name}'),
                          constraints: const BoxConstraints(minWidth: 22),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: AppRadius.full,
                          ),
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textOnDark,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        )
                      else if (selected)
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: _NavigationColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

Future<void> _signOut(BuildContext context) async {
  await Supabase.instance.client.auth.signOut();
  if (context.mounted) context.go('/login');
}
