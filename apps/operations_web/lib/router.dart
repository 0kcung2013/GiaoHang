import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_business/giaohang_business.dart';
import 'package:giaohang_config/giaohang_config.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/admin/screens/admin_shell_screen.dart';
import 'features/support_digital_twin/support_digital_twin_screen.dart';
import 'features/admin/models/admin_section.dart';
import 'features/account_controls/screens/account_controls_screen.dart';
import 'features/auth/operations_login_screen.dart';
import 'features/auth/unauthorized_screen.dart';
import 'features/risk_reports/screens/support_risk_reports_screen.dart';
import 'features/support/demo/support_sample_button.dart';
import 'features/support/screens/support_home_screen.dart';
import 'features/support/screens/support_case_screen.dart';
import 'features/support/notifications/support_request_alerts_host.dart';
import 'features/support_orders/screens/support_orders_screen.dart';
import 'features/goods_recovery/goods_recovery_alerts_host.dart';
import 'features/returns/screens/support_returns_screen.dart';
import 'features/support_transactions/screens/support_transactions_screen.dart';
import 'features/support_monitoring/screens/support_monitoring_screen.dart';
import 'features/support_reviews/support_review_case_screen.dart';
import 'features/support_reviews/support_reviews_screen.dart';
import 'features/support/widgets/support_workspace_scaffold.dart';
import 'features/system_announcements/screens/system_announcements_screen.dart';

class _OperationsAuthNotifier extends ChangeNotifier {
  _OperationsAuthNotifier() {
    final client = Supabase.instance.client;
    _singleSessionController = SupabaseSingleSessionController(client: client);
    _subscription = client.auth.onAuthStateChange.listen((state) {
      unawaited(_singleSessionController.handleAuthState(state));
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;
  late final SupabaseSingleSessionController _singleSessionController;

  @override
  void dispose() {
    _subscription.cancel();
    unawaited(_singleSessionController.dispose());
    super.dispose();
  }
}

Future<({String? role, String? customerType})> _currentAccess() async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return (role: null, customerType: null);
  final row = await client
      .from('users')
      .select('role,customer_type')
      .eq('id', user.id)
      .maybeSingle();
  return (
    role: row?['role']?.toString(),
    customerType: row?['customer_type']?.toString(),
  );
}

GoRouter createOperationsRouter() {
  final client = Supabase.instance.client;
  final authNotifier = _OperationsAuthNotifier();
  return GoRouter(
    initialLocation: '/',
    refreshListenable: authNotifier,
    redirect: (_, state) async {
      final user = client.auth.currentUser;
      final location = state.matchedLocation;
      if (user == null) return location == '/login' ? null : '/login';

      final access = await _currentAccess();
      final role = access.role;
      final businessRedirect = businessPortalRedirect(
        path: location,
        role: role,
        customerType: access.customerType,
      );
      if (businessRedirect != null || isBusinessLocation(location)) {
        return businessRedirect;
      }
      if (role != 'admin' && role != 'support') {
        return location == '/unauthorized' ? null : '/unauthorized';
      }
      if (location == '/' || location == '/login') {
        return role == 'admin' ? '/admin-home' : '/support-overview';
      }
      if (location.startsWith('/admin') && role != 'admin') {
        return '/support-overview';
      }
      if (location.startsWith('/support') &&
          role != 'support' &&
          role != 'admin') {
        return '/unauthorized';
      }
      if (role == 'admin' && location.startsWith('/support')) {
        if (location.startsWith('/support-ticket/')) {
          return '/admin-ticket/${state.pathParameters['id'] ?? location.split('/').last}';
        }
        if (location.startsWith('/support-case/')) {
          return '/admin-case/${state.pathParameters['id'] ?? location.split('/').last}';
        }
        if (location.startsWith('/support-review/')) {
          return '/admin-review/${state.pathParameters['id']}';
        }
        final section = switch (location) {
          '/support-accounts' => AdminSection.accounts,
          '/support-orders' => AdminSection.orders,
          '/support-reviews' => AdminSection.reviews,
          '/support-transactions' => AdminSection.transactions,
          '/support-announcements' => AdminSection.announcements,
          '/support-monitoring' => AdminSection.journeys,
          '/support-monitoring/cases' => AdminSection.monitoring,
          _ => AdminSection.overview,
        };
        return Uri(
          path: '/admin-home',
          queryParameters: {
            ...state.uri.queryParameters,
            'section': section.slug,
          },
        ).toString();
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(path: '/login', builder: (_, _) => const OperationsLoginScreen()),
      supabaseBusinessRoutes(client),
      GoRoute(
        path: '/unauthorized',
        builder: (_, _) => const UnauthorizedScreen(),
      ),
      ShellRoute(
        builder: (_, _, child) => GoodsRecoveryAlertsHost(child: child),
        routes: [
          GoRoute(
            path: '/admin-review/:id',
            builder: (_, state) => AdminShellScreen(
              section: AdminSection.reviews,
              detail: SupportReviewCaseScreen(
                key: ValueKey(state.pathParameters['id']),
                id: state.pathParameters['id']!,
                admin: true,
              ),
            ),
          ),
          GoRoute(
            path: '/admin-home',
            builder: (_, state) => AdminShellScreen(
              section: AdminSection.parse(state.uri.queryParameters['section']),
              query: state.uri.queryParameters['q'] ?? '',
              view: state.uri.queryParameters['view'] ?? '',
              riskReportId: state.uri.queryParameters['risk'],
              ticketId: state.uri.queryParameters['ticket'],
            ),
          ),
          GoRoute(
            path: '/admin-ticket/:id',
            builder: (_, state) => AdminShellScreen(
              section: AdminSection.accounts,
              detail: SupportCaseScreen(
                key: ValueKey(state.pathParameters['id']),
                id: state.pathParameters['id']!,
              ),
            ),
          ),
          GoRoute(
            path: '/admin-case/:id',
            builder: (_, state) => AdminShellScreen(
              section: AdminSection.accounts,
              detail: SupportCaseScreen(
                key: ValueKey(state.pathParameters['id']),
                id: state.pathParameters['id']!,
                risk: true,
              ),
            ),
          ),
        ],
      ),
      ShellRoute(
        builder: (_, _, child) => GoodsRecoveryAlertsHost(
          child: SupportRequestAlertsHost(child: child),
        ),
        routes: [
          GoRoute(
            path: '/support-ticket/:id',
            builder: (_, state) => SupportCaseScreen(
              key: ValueKey(state.pathParameters['id']),
              id: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/support-case/:id',
            builder: (_, state) => SupportCaseScreen(
              key: ValueKey(state.pathParameters['id']),
              id: state.pathParameters['id']!,
              risk: true,
            ),
          ),
          GoRoute(
            path: '/support-reviews',
            builder: (_, _) => const SupportReviewsScreen(),
          ),
          GoRoute(
            path: '/support-review/:id',
            builder: (_, state) => SupportReviewCaseScreen(
              key: ValueKey(state.pathParameters['id']),
              id: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/support-digital-twin',
            redirect: (_, state) =>
                state.uri.replace(path: '/support-overview').toString(),
          ),
          GoRoute(
            path: '/support-overview',
            builder: (_, _) => const SupportDigitalTwinScreen(),
          ),
          GoRoute(
            path: '/support-home',
            builder: (_, state) => SupportHomeScreen(
              workQueue: true,
              digitalTwin: true,
              showSampleInQueue: showSamplesInLocalQueue,
              initialTicketId: state.uri.queryParameters['ticket'],
            ),
          ),
          GoRoute(
            path: '/support-monitoring',
            builder: (_, state) {
              final query = state.uri.queryParameters;
              final orderId = query['order'];
              final ticketId = query['ticket'];
              final openJourneys =
                  (ticketId?.isNotEmpty != true) &&
                  (query['view'] == 'archives' ||
                      (orderId?.isNotEmpty ?? false));
              return SupportMonitoringScreen(
                initialOrderId: orderId,
                initialTicketId: ticketId,
                initialMode: openJourneys
                    ? MonitoringWorkspaceMode.journeys
                    : MonitoringWorkspaceMode.incidents,
              );
            },
          ),
          GoRoute(
            path: '/support-monitoring/cases',
            builder: (_, _) => const SupportHomeScreen(monitoring: true),
          ),
          GoRoute(
            path: '/support-orders',
            builder: (_, _) => const SupportOrdersScreen(),
          ),
          GoRoute(
            path: '/support-returns',
            builder: (_, _) => const SupportReturnsScreen(),
          ),
          GoRoute(
            path: '/support-transactions',
            builder: (_, _) => const SupportTransactionsScreen(),
          ),
          GoRoute(
            path: '/support-announcements',
            builder: (_, _) => const SupportWorkspaceScaffold(
              activeSection: SupportWorkspaceSection.announcements,
              body: SystemAnnouncementsScreen(),
            ),
          ),
          GoRoute(
            path: '/support-accounts',
            builder: (_, state) => AccountControlsScreen(
              initialSearch: state.uri.queryParameters['q'] ?? '',
              riskReportId: state.uri.queryParameters['risk'],
              ticketId: state.uri.queryParameters['ticket'],
            ),
          ),
          GoRoute(
            path: '/support-risk',
            builder: (_, state) => SupportRiskReportsScreen(
              initialReportId: state.uri.queryParameters['risk'],
            ),
          ),
        ],
      ),
    ],
  );
}
