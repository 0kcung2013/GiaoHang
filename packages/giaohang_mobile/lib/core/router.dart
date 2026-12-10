import 'dart:async';
import '../features/customer/business/employee_invitation_screen.dart';
import 'mobile_app_role.dart';
import 'models/user_model.dart';
import '../features/customer/screens/account/customer_classification_screen.dart';
import 'mobile_route_policy.dart';

import 'package:flutter/widgets.dart';
import 'package:giaohang_config/giaohang_config.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../features/auth/screens/driver_approval/driver_approval_screen.dart';
import '../features/auth/screens/driver_auth/driver_auth_screen.dart';
import '../features/auth/screens/login/login_screen.dart';
import '../features/auth/screens/register/register_screen.dart';
import '../features/customer/screens/create_order/create_order_screen.dart';
import '../features/customer/screens/create_order/models/order_recreate_draft.dart';
import '../features/customer/screens/create_order/order_confirmation_screen.dart';
import '../features/customer/screens/create_order/order_success_screen.dart';
import '../features/customer/screens/home/home_screen.dart';
import '../features/driver/screens/driver_shell_screen.dart';
import '../features/driver/violations/driver_violation_repository.dart';
import '../features/driver/violations/driver_violations_screen.dart';
import '../features/auth/screens/operations_required_screen.dart';
import '../features/auth/screens/unsupported_role_screen.dart';
import '../features/assistant/screens/assistant_chat_screen.dart';
import '../features/help_center/screens/help_center_screen.dart';

class _AuthStateNotifier extends ChangeNotifier {
  StreamSubscription? _subscription;
  late final SupabaseSingleSessionController _singleSessionController;

  void start(MobileAppRole role) {
    final client = Supabase.instance.client;
    _singleSessionController = SupabaseSingleSessionController(client: client);
    _subscription = client.auth.onAuthStateChange.listen((state) {
      unawaited(_handleAuthState(state, role));
      notifyListeners();
    });
  }

  Future<void> _handleAuthState(AuthState state, MobileAppRole role) async {
    try {
      final user = state.session?.user;
      if (user != null) {
        final record = await Supabase.instance.client
            .from('users')
            .select('role')
            .eq('id', user.id)
            .maybeSingle();
        // Logging into the wrong app must not revoke the correct app session.
        if (!role.accepts(record?['role'] as String?)) return;
      }
      await _singleSessionController.handleAuthState(state);
    } catch (_) {
      // Router/backend still enforce access if session synchronization fails.
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    unawaited(_singleSessionController.dispose());
    super.dispose();
  }
}

Future<String?> _fetchDriverApproval(SupabaseClient supabase) async {
  try {
    final result = await supabase.rpc('get_my_driver_account_profile');
    if (result is! Map) return null;
    return result['approval_status']?.toString();
  } catch (_) {
    return null;
  }
}

typedef CustomerBusinessPortal = ({String homePath, ShellRoute routes});

GoRouter createRouter({
  required String initialLocation,
  MobileAppRole role = MobileAppRole.customer,
  CustomerBusinessPortal? customerBusinessPortal,
}) {
  final authNotifier = _AuthStateNotifier();
  authNotifier.start(role);

  return _MobileRouter(
    initialLocation: initialLocation,
    refreshListenable: authNotifier,
    redirect: (context, state) async {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      final loggedIn = user != null;
      final location = state.matchedLocation;
      String? accountRole;
      String? approval;
      var customerClassified = true;
      var employeeWaiting = false;
      var businessOwner = false;
      final customerHomeSecondaryTab =
          location == '/customer-home' &&
          const [
            'orders',
            'tracking',
            'account',
          ].contains(state.uri.queryParameters['tab']);
      if (user != null) {
        final result = await supabase
            .from('users')
            .select(
              'role,customer_type,business_name,business_address,business_employee_mode',
            )
            .eq('id', user.id)
            .maybeSingle();
        accountRole = result?['role'] as String?;
        if (role == MobileAppRole.customer && accountRole == 'customer') {
          final profile = UserModel.fromJson(result!);
          customerClassified = profile.hasCustomerClassification;
          businessOwner =
              customerClassified &&
              profile.customerType == 'business' &&
              !profile.businessEmployeeMode;
          if (profile.businessEmployeeMode) {
            final workspace = await supabase.rpc('get_business_workspace');
            employeeWaiting =
                workspace is! Map || workspace['owner_id'] == null;
          }
          // Existing customers can still access active orders and support.
          if (customerHomeSecondaryTab) customerClassified = true;
        }
        if (role == MobileAppRole.driver &&
            role.accepts(accountRole) &&
            location != '/register') {
          approval = await _fetchDriverApproval(supabase);
        }
      }
      return mobileRouteRedirect(
        app: role,
        location: location,
        signedIn: loggedIn,
        accountRole: accountRole,
        driverApproval: approval,
        customerClassified: customerClassified,
        employeeWaiting: employeeWaiting,
        businessHomeRoute: customerBusinessPortal?.homePath,
        businessOwner: businessOwner,
        customerHomeSecondaryTab: customerHomeSecondaryTab,
      );
    },
    routes: [
      if (role == MobileAppRole.customer && customerBusinessPortal != null)
        customerBusinessPortal.routes,
      if (role == MobileAppRole.customer)
        GoRoute(
          path: '/employee-invitations',
          builder: (_, _) => const EmployeeInvitationScreen(),
        ),
      if (role == MobileAppRole.customer)
        GoRoute(
          path: '/customer-classification',
          builder: (_, _) =>
              const CustomerClassificationScreen(onboarding: true),
        ),
      GoRoute(
        path: '/help',
        builder: (_, state) => HelpCenterScreen(
          role: role,
          sourceScreen: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: '/assistant',
        builder: (_, state) => AssistantChatScreen(
          role: role,
          screenContext: state.uri.queryParameters['screen'],
        ),
      ),
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(
        path: '/login',
        builder: (_, _) => role == MobileAppRole.customer
            ? const LoginScreen()
            : const DriverAuthScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => role == MobileAppRole.customer
            ? const RegisterScreen()
            : const DriverAuthScreen(register: true),
      ),
      if (role == MobileAppRole.driver)
        GoRoute(
          path: '/driver-pending',
          builder: (_, _) => const DriverApprovalScreen(),
        ),
      if (role == MobileAppRole.customer)
        GoRoute(
          path: '/customer-home',
          builder: (_, state) {
            final tab = state.uri.queryParameters['tab'];
            final code = state.uri.queryParameters['code'];
            final initialTab = switch (tab) {
              'orders' => 1,
              'tracking' => 2,
              'account' => 3,
              _ => 0,
            };
            return CustomerHomeScreen(
              initialTab: initialTab,
              initialTrackingCode: code,
              initialOrderHistory:
                  state.uri.queryParameters['view'] == 'history',
            );
          },
        ),
      if (role == MobileAppRole.customer)
        GoRoute(
          path: '/customer/create-order',
          builder: (_, state) {
            final draft = state.extra is OrderRecreateDraft
                ? state.extra as OrderRecreateDraft
                : null;
            return CreateOrderScreen(initialDraft: draft);
          },
          routes: [
            if (role == MobileAppRole.customer)
              GoRoute(
                path: '/employee-invitations',
                builder: (_, _) => const EmployeeInvitationScreen(),
              ),
            GoRoute(
              path: 'confirm',
              builder: (_, state) {
                final formData = state.extra as dynamic;
                return OrderConfirmationScreen(formData: formData as dynamic);
              },
            ),
            GoRoute(
              path: 'success',
              builder: (_, state) {
                final extra = state.extra;
                final map = extra is Map
                    ? Map<String, dynamic>.from(extra)
                    : <String, dynamic>{};
                return OrderSuccessScreen(
                  orderId: map['orderId']?.toString() ?? '',
                  trackingCode: map['trackingCode']?.toString() ?? '',
                  deliveryFee: (map['deliveryFee'] as num?)?.toDouble() ?? 0,
                  distanceKm: (map['distanceKm'] as num?)?.toDouble(),
                );
              },
            ),
          ],
        ),
      if (role == MobileAppRole.driver)
        GoRoute(
          path: '/driver-home',
          builder: (_, state) {
            final tab = state.uri.queryParameters['tab'];
            final initialTab = switch (tab) {
              'orders' => 1,
              'earnings' => 2,
              'account' => 3,
              _ => 0,
            };
            return DriverShellScreen(initialTab: initialTab);
          },
        ),
      if (role == MobileAppRole.driver) ...[
        GoRoute(
          path: driverViolationsPath,
          builder: (_, _) => const DriverViolationsScreen(),
        ),
        GoRoute(
          path: '$driverViolationsPath/:id',
          builder: (_, state) => DriverViolationsScreen(
            key: ValueKey(state.pathParameters['id']),
            id: state.pathParameters['id'],
          ),
        ),
      ],
      GoRoute(
        path: '/operations-required',
        builder: (_, _) => const OperationsRequiredScreen(),
      ),
      GoRoute(
        path: '/unsupported-role',
        builder: (_, _) => UnsupportedRoleScreen(expectedRole: role),
      ),
    ],
  );
}

class _MobileRouter extends GoRouter {
  _MobileRouter({
    required super.initialLocation,
    required _AuthStateNotifier refreshListenable,
    required GoRouterRedirect redirect,
    required List<RouteBase> routes,
  }) : _authNotifier = refreshListenable,
       super.routingConfig(
         refreshListenable: refreshListenable,
         routingConfig: ValueNotifier(
           RoutingConfig(routes: routes, redirect: redirect),
         ),
       );
  final _AuthStateNotifier _authNotifier;
  @override
  void dispose() {
    super.dispose();
    _authNotifier.dispose();
  }
}
