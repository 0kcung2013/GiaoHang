import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'business_sections.dart';
import 'data/business_repository.dart';
import 'dialogs/business_date_range_dialog.dart';
import 'screens/business_finance_screen.dart';
import 'screens/business_members_screen.dart';
import 'screens/business_order_detail_screen.dart';
import 'screens/business_orders_screen.dart';
import 'screens/business_overview_screen.dart';
import 'widgets/business_frame.dart';
import 'widgets/business_finance_charts.dart';
import 'widgets/business_report_charts.dart';
import 'widgets/business_report_filters.dart';

export 'business_sections.dart' show businessHomePath, isBusinessLocation;

String? businessPortalRedirect({
  required String path,
  required String? role,
  required String? customerType,
}) {
  final owner = role == 'customer' && customerType == 'business';
  if (isBusinessLocation(path)) return owner ? null : '/unauthorized';
  return owner ? businessHomePath : null;
}

ShellRoute supabaseBusinessRoutes(
  SupabaseClient client, {
  String? customerAccountLocation,
}) => businessRoutes(
  ownerId: () => client.auth.currentUser!.id,
  signOut: client.auth.signOut,
  repository: () =>
      SupabaseBusinessRepository(client, client.auth.currentUser!.id),
  reports: SupabaseBusinessReportRepository(client),
  customerAccountLocation: customerAccountLocation,
);

ShellRoute businessRoutes({
  required String Function() ownerId,
  required Future<void> Function() signOut,
  required BusinessRepository Function() repository,
  BusinessReportRepository? reports,
  String? customerAccountLocation,
}) => ShellRoute(
  builder: (context, state, child) {
    if (state.uri.path == businessHomePath) {
      return Material(type: MaterialType.transparency, child: child);
    }
    return BusinessFrame(
      key: ValueKey(ownerId()),
      signOut: signOut,
      customerAccountLocation: customerAccountLocation,
      active: _section(state.uri.path),
      period: _period(state),
      child: child,
    );
  },
  routes: [
    GoRoute(
      path: businessHomePath,
      builder: (_, _) => BusinessOverviewScreen(
        key: ValueKey(ownerId()),
        repository: repository(),
        signOut: signOut,
        accountLocation: customerAccountLocation,
      ),
    ),
    GoRoute(
      path: BusinessSection.people.path,
      builder: (_, state) => BusinessMembersScreen(
        key: ValueKey(state.uri),
        repository: repository(),
        period: _period(state),
        memberId: state.uri.queryParameters['member'],
        initialTab:
            BusinessMemberTab.values
                .asNameMap()[state.uri.queryParameters['tab']] ??
            BusinessMemberTab.active,
      ),
    ),
    GoRoute(
      path: BusinessSection.orders.path,
      builder: (_, state) => BusinessOrdersScreen(
        key: ValueKey(state.uri),
        repository: repository(),
        period: _period(state),
        phase: BusinessOrderPhase.values
            .asNameMap()[state.uri.queryParameters['status']],
        actor: _orderId(state.uri.queryParameters['actor']),
      ),
      routes: [
        GoRoute(
          path: ':id',
          builder: (_, state) {
            final id = _orderId(state.pathParameters['id']);
            if (id == null) {
              return const Center(
                child: BusinessLoadNote(message: 'Mã đơn không hợp lệ.'),
              );
            }
            return BusinessOrderDetailScreen(
              key: ValueKey(id),
              repository: repository(),
              orderId: id,
            );
          },
        ),
      ],
    ),
    GoRoute(
      path: BusinessSection.finance.path,
      builder: (_, state) => BusinessFinanceScreen(
        key: ValueKey(state.uri),
        repository: repository(),
        period: _period(state),
        initialRange: _reportPeriod(state),
        orderId: _orderId(state.uri.queryParameters['order']),
        orderCode: state.uri.queryParameters['code'],
        initialView: BusinessFinanceView.values
            .asNameMap()[state.uri.queryParameters['view']],
      ),
    ),
    GoRoute(
      path: BusinessSection.reports.path,
      builder: (_, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: BusinessHeading(title: BusinessSection.reports.label),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: BusinessReportPanel(
                  key: ValueKey(state.uri),
                  customerId: ownerId(),
                  repository: reports,
                  portalLayout: true,
                  initialPeriod: _reportPeriod(state),
                  pickDateRange: showBusinessDateRangeDialog,
                  controlColor: BusinessPalette.green,
                  filterBuilder: (context, report, change) =>
                      BusinessReportFilters(
                        key: ValueKey(report.generatedAt),
                        report: report,
                        repository: repository(),
                        change: change,
                      ),
                  summaryBuilder: (_, report, _) => BusinessReportCharts(
                    key: ValueKey((
                      report.start,
                      report.end,
                      report.generatedAt,
                    )),
                    report: report,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ],
);

BusinessSection? _section(String location) => BusinessSection.values
    .where(
      (section) =>
          location == section.path || location.startsWith('${section.path}/'),
    )
    .firstOrNull;

final _idPattern = RegExp(
  r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
  caseSensitive: false,
);
String? _orderId(String? value) =>
    value != null && _idPattern.hasMatch(value) ? value : null;

BusinessPeriod _period(GoRouterState state) => BusinessPeriod.parse(
  state.uri.queryParameters['period'],
  fallback: BusinessPeriod.month,
);

DateTimeRange? _reportPeriod(GoRouterState state) {
  final query = state.uri.queryParameters;
  final start = _reportDate(query['start']);
  final end = _reportDate(query['end']);
  if (start != null &&
      end != null &&
      !start.isBefore(DateTime(2020)) &&
      !end.isAfter(DateTime(VietnamTime.now().year + 1, 1, 1)) &&
      !end.isBefore(start) &&
      end.difference(start).inDays < 366) {
    return DateTimeRange(start: start, end: end);
  }
  return query.containsKey('period') ? _period(state).range() : null;
}

DateTime? _reportDate(String? value) {
  if (value == null) return null;
  final date = DateTime.tryParse(value);
  if (date == null || date.toIso8601String().split('T').first != value) {
    return null;
  }
  return date;
}
