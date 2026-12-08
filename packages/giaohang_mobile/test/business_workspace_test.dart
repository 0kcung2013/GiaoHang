import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_mobile/features/customer/business/business_repository.dart';
import 'package:giaohang_mobile/features/customer/business/business_workspace_screen.dart';
import 'package:giaohang_mobile/features/customer/business/business_strings.dart';
import 'package:giaohang_mobile/features/customer/business/dialogs/business_record_sheet.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/widgets/customer_order_wallet_panel.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'helpers/utraffic_capture_fonts.dart';

class _Repository extends BusinessRepository {
  _Repository(this.value)
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  BusinessWorkspace value;
  final calls = <String>[];
  @override
  Future<BusinessWorkspace> workspace() async => value;
  @override
  Future<List<Map<String, dynamic>>> recentOrders({
    required String ownerId,
    required DateTime start,
    int limit = 1000,
  }) async => const [];
  @override
  Future<void> membership(String action, {String? email, String? id}) async {
    calls.add('$action:${email ?? id}');
    value = BusinessWorkspace(
      ownerId: value.ownerId,
      isOwner: value.isOwner,
      businessName: value.businessName,
      members: action == 'invite'
          ? [BusinessMembership(id: 'm1', email: email!, status: 'pending')]
          : [],
      invitations: const [],
    );
  }
}

void main() {
  testWidgets('audit detail exposes server balance snapshot and reference', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showBusinessRecord(context, 'audit', {
                'id': 'event-1',
                'transaction_id': 'transaction-1',
                'actor_name': 'Nhân viên A',
                'created_at': '2026-11-15T03:00:00Z',
                'details': {
                  'amount': 25000,
                  'available_delta': -25000,
                  'metadata': {
                    'balance_before': 100000,
                    'balance_after': 75000,
                    'payment_state': 'reserved',
                  },
                },
              }),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    expect(find.text('100.000đ'), findsOneWidget);
    expect(find.text('75.000đ'), findsOneWidget);
    expect(find.text('transaction-1'), findsOneWidget);
    expect(find.text('Đang giữ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  if (const bool.fromEnvironment('CAPTURE_BUSINESS_PREVIEW')) {
    setUpAll(prepareUtrafficCaptureFonts);
  }
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1200, 800),
  ]) {
    testWidgets('owner dashboard and invite fit $size at large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository(
        const BusinessWorkspace(
          ownerId: 'owner',
          isOwner: true,
          businessName: 'Cửa hàng Minh Anh',
        ),
      );
      final previewKey = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessRepositoryProvider.overrideWithValue(repository),
            businessWorkspaceProvider.overrideWith(
              (ref) => ref.watch(businessRepositoryProvider).workspace(),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(
              fontFamily: AppTextStyles.bodyMedium.fontFamily,
              colorSchemeSeed: AppColors.accent,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: previewKey,
              child: const BusinessWorkspaceScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (const bool.fromEnvironment('CAPTURE_BUSINESS_PREVIEW') &&
          size.width == 390) {
        final boundary =
            previewKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('.tmp').createSync(recursive: true);
          await File(
            '.tmp/business_workspace.png',
          ).writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.scrollUntilVisible(find.text(BusinessText.invite), 150);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(BusinessText.invite));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BusinessText.invite));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'invalid');
      await tester.tap(
        find.widgetWithText(FilledButton, BusinessText.invite).last,
      );
      await tester.pumpAndSettle();
      expect(find.text(BusinessText.invalidEmail), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'staff@example.com');
      await tester.tap(
        find.widgetWithText(FilledButton, BusinessText.invite).last,
      );
      await tester.pumpAndSettle();
      expect(repository.calls, ['invite:staff@example.com']);
      await tester.scrollUntilVisible(find.text('staff@example.com'), 150);
      expect(find.text(BusinessText.pending), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.scrollUntilVisible(find.text(BusinessText.orders), 150);
      expect(find.text(BusinessText.orders), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('employee accepts invitation and cannot see owner navigation', (
    tester,
  ) async {
    final repository = _Repository(
      const BusinessWorkspace(
        invitations: [
          BusinessMembership(
            id: 'invitation',
            email: 'staff@example.com',
            status: 'pending',
            businessName: 'Minh Anh',
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          businessRepositoryProvider.overrideWithValue(repository),
          businessWorkspaceProvider.overrideWith(
            (ref) => ref.watch(businessRepositoryProvider).workspace(),
          ),
        ],
        child: const MaterialApp(home: BusinessWorkspaceScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(BusinessText.transactions), findsNothing);
    expect(find.text(BusinessText.invite), findsNothing);
    await tester.tap(find.text(BusinessText.accept));
    await tester.pumpAndSettle();
    expect(repository.calls, ['accept:invitation']);
    expect(find.text(BusinessText.accept), findsNothing);
  });
  testWidgets('shared wallet panel never reads personal wallet balance', (
    tester,
  ) async {
    // No Supabase initialization or wallet overrides: business panel must not read them.
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CustomerOrderWalletPanel(
              deliveryFee: 25000,
              businessWallet: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(BusinessText.mainWallet), findsOneWidget);
    expect(find.text('25.000đ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
