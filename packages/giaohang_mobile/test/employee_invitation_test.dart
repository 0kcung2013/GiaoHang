import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'helpers/utraffic_capture_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:giaohang_mobile/core/mobile_app_role.dart';
import 'package:giaohang_mobile/core/mobile_route_policy.dart';
import 'package:giaohang_mobile/core/models/user_model.dart';
import 'package:giaohang_mobile/features/customer/business/business_repository.dart';
import 'package:giaohang_mobile/features/customer/business/employee_invitation_screen.dart';
import 'package:giaohang_mobile/features/customer/business/business_strings.dart';
import 'package:giaohang_mobile/features/customer/screens/account/providers/customer_account_providers.dart';
import 'helpers/customer_account_fixtures.dart';
import 'package:giaohang_mobile/features/customer/screens/account/customer_classification_screen.dart';
import 'package:giaohang_mobile/features/customer/screens/account/constants/customer_classification_strings.dart';

class _Repository extends BusinessRepository {
  _Repository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  bool mode = true;
  bool active = false;
  bool fail = false;
  List<BusinessMembership> invitations = [];
  final actions = <String>[];
  @override
  Future<BusinessWorkspace> workspace() async => BusinessWorkspace(
    ownerId: active ? 'owner' : null,
    invitations: invitations,
  );
  @override
  Future<void> chooseEmployee(bool enabled) async {
    mode = enabled;
  }

  @override
  Future<void> membership(String action, {String? email, String? id}) async {
    actions.add(action);
    if (fail) throw Exception('offline');
    active = action == 'accept';
    invitations = [];
  }
}

Future<GoRouter> _pumpEmployee(
  WidgetTester tester,
  _Repository repository, {
  bool classification = false,
}) async {
  final previewKey = GlobalKey();
  final router = GoRouter(
    initialLocation: classification
        ? '/customer-classification'
        : '/employee-invitations',
    routes: [
      GoRoute(
        path: '/employee-invitations',
        builder: (_, _) => const EmployeeInvitationScreen(),
      ),
      GoRoute(
        path: '/customer-home',
        builder: (_, _) => const Scaffold(body: Text('Home destination')),
      ),
      GoRoute(
        path: '/customer-classification',
        builder: (_, _) => classification
            ? const CustomerClassificationScreen(onboarding: true)
            : const Scaffold(body: Text('Choose destination')),
      ),
      GoRoute(
        path: '/help',
        builder: (_, _) => const Scaffold(body: Text('Help destination')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        customerAccountUserIdProvider.overrideWithValue('employee'),
        customerAccountProfileProvider.overrideWith(
          (_) async => UserModel.fromJson({
            ...customerAccountFixture.toJson(),
            'id': 'employee',
            'email': 'staff@example.com',
            'customer_type': repository.active ? 'individual' : null,
            'business_employee_mode': repository.mode,
          }),
        ),
        businessRepositoryProvider.overrideWithValue(repository),
        businessWorkspaceProvider.overrideWith(
          (ref) => ref.watch(businessRepositoryProvider).workspace(),
        ),
      ],
      child: MaterialApp.router(
        theme: ThemeData(
          fontFamily: AppTextStyles.bodyMedium.fontFamily,
          colorSchemeSeed: AppColors.accent,
        ),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: RepaintBoundary(key: previewKey, child: child!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (const bool.fromEnvironment('CAPTURE_EMPLOYEE_PREVIEW') &&
      tester.view.physicalSize.width == 390) {
    final boundary =
        previewKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('.tmp').createSync(recursive: true);
      await File(
        '.tmp/employee_waiting.png',
      ).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }
  return router;
}

void main() {
  if (const bool.fromEnvironment('CAPTURE_EMPLOYEE_PREVIEW')) {
    setUpAll(prepareUtrafficCaptureFonts);
  }
  testWidgets('new employee selects third choice and goes to invitations', (
    tester,
  ) async {
    final repository = _Repository()..mode = false;
    await _pumpEmployee(tester, repository, classification: true);
    expect(find.text(CustomerClassificationStrings.individual), findsOneWidget);
    expect(find.text(CustomerClassificationStrings.business), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(CustomerClassificationStrings.employee),
      150,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(CustomerClassificationStrings.employee));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    await tester.scrollUntilVisible(
      find.text(CustomerClassificationStrings.save),
      150,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(CustomerClassificationStrings.save));
    await tester.pumpAndSettle();
    expect(repository.mode, isTrue);
    expect(find.text(BusinessText.invitationTitle), findsOneWidget);
    expect(find.text('Home destination'), findsNothing);
  });
  test(
    'waiting employee cannot open other routes or bypass via existing orders',
    () {
      for (final route in [
        '/customer-home',
        '/customer/create-order',
        '/register',
        '/customer-classification',
        '/login',
      ]) {
        expect(
          mobileRouteRedirect(
            app: MobileAppRole.customer,
            location: route,
            signedIn: true,
            accountRole: 'customer',
            customerClassified: true,
            employeeWaiting: true,
          ),
          '/employee-invitations',
        );
      }
      expect(
        mobileRouteRedirect(
          app: MobileAppRole.customer,
          location: '/help',
          signedIn: true,
          accountRole: 'customer',
          employeeWaiting: true,
        ),
        isNull,
      );
      expect(
        mobileRouteRedirect(
          app: MobileAppRole.customer,
          location: '/employee-invitations',
          signedIn: true,
          accountRole: 'customer',
          employeeWaiting: false,
        ),
        '/customer-home',
      );
      expect(
        mobileRouteRedirect(
          app: MobileAppRole.customer,
          location: '/employee-invitations',
          signedIn: false,
          employeeWaiting: true,
        ),
        '/login',
      );
    },
  );
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1200, 800),
  ]) {
    testWidgets('empty employee gate fits $size and allows choosing again', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository();
      await _pumpEmployee(tester, repository);
      expect(find.text('staff@example.com'), findsOneWidget);
      expect(find.text(BusinessText.orders), findsNothing);
      await tester.scrollUntilVisible(
        find.text(BusinessText.chooseAgain),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(BusinessText.chooseAgain));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BusinessText.chooseAgain));
      await tester.pumpAndSettle();
      expect(find.text('Choose destination'), findsOneWidget);
      expect(repository.mode, isFalse);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'accept opens app only after server success; failure stays on invitation',
    (tester) async {
      final repository = _Repository()
        ..fail = true
        ..invitations = [
          const BusinessMembership(
            id: 'invite',
            email: 'staff@example.com',
            status: 'pending',
            businessName: 'Shop',
          ),
        ];
      await _pumpEmployee(tester, repository);
      await tester.ensureVisible(find.text(BusinessText.accept));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BusinessText.accept));
      await tester.pumpAndSettle();
      expect(find.text('Home destination'), findsNothing);
      expect(find.text(BusinessText.actionError), findsOneWidget);
      repository.fail = false;
      await tester.tap(find.text(BusinessText.accept));
      await tester.pumpAndSettle();
      expect(find.text('Home destination'), findsOneWidget);
      expect(repository.actions, ['accept', 'accept']);
    },
  );
  testWidgets('declining invitation keeps employee on waiting screen', (
    tester,
  ) async {
    final repository = _Repository()
      ..invitations = [
        const BusinessMembership(
          id: 'invite',
          email: 'staff@example.com',
          status: 'pending',
          businessName: 'Shop',
        ),
      ];
    await _pumpEmployee(tester, repository);
    await tester.ensureVisible(find.text(BusinessText.decline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(BusinessText.decline));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(BusinessText.waiting),
      -160,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(BusinessText.waiting), findsOneWidget);
    expect(find.text('Home destination'), findsNothing);
    expect(repository.actions, ['decline']);
  });
}
