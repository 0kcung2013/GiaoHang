import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_mobile/core/models/user_model.dart';
import 'package:giaohang_mobile/features/customer/screens/account/customer_classification_screen.dart';
import 'package:giaohang_mobile/features/customer/screens/account/providers/customer_account_providers.dart';
import 'helpers/customer_account_fixtures.dart';

void main() {
  testWidgets(
    'completed profile exits onboarding instead of trapping customer in summary',
    (tester) async {
      final profile = UserModel.fromJson({
        ...customerAccountFixture.toJson(),
        'customer_type': 'business',
        'business_name': 'Shop',
        'business_address': 'Address',
      });
      final router = GoRouter(
        initialLocation: '/customer-classification',
        routes: [
          GoRoute(
            path: '/customer-classification',
            builder: (_, _) =>
                const CustomerClassificationScreen(onboarding: true),
          ),
          GoRoute(
            path: '/customer-home',
            builder: (_, _) =>
                const Scaffold(body: Text('Account destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customerAccountProfileProvider.overrideWith((_) async => profile),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Account destination'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['tab'],
        'account',
      );
      expect(find.text('Hồ sơ kinh doanh'), findsNothing);
    },
  );

  testWidgets(
    'account profile remains readable and exposes business management',
    (tester) async {
      final profile = UserModel.fromJson({
        ...customerAccountFixture.toJson(),
        'customer_type': 'business',
        'business_name': 'Shop',
        'business_address': 'Address',
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customerAccountProfileProvider.overrideWith((_) async => profile),
          ],
          child: const MaterialApp(home: CustomerClassificationScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hồ sơ kinh doanh'), findsOneWidget);
      expect(find.text('Quản lý doanh nghiệp'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
