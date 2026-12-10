import 'package:giaohang_mobile/features/driver/screens/free_pick/widgets/free_pick_status_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('describes all searchable FreePick orders without a 2 km limit', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FreePickStatusOverlay(
            count: 2,
            isLoading: false,
            isEnabled: true,
            radiusMeters: 3000,
          ),
        ),
      ),
    );

    expect(find.text('2 đơn • ≤ 3 km đường đi'), findsOneWidget);
  });

  testWidgets('uses neutral loading copy for the searchable viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FreePickStatusOverlay(
            count: 0,
            isLoading: true,
            isEnabled: true,
            radiusMeters: 2500,
          ),
        ),
      ),
    );

    expect(find.text('Đang tìm đơn ≤ 2,5 km đường đi'), findsOneWidget);
  });

  testWidgets('shows the current radius at the default automatic radius', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FreePickStatusOverlay(
            count: 0,
            isLoading: false,
            isEnabled: true,
            radiusMeters: 2000,
          ),
        ),
      ),
    );

    expect(find.text('Phạm vi tìm đơn ≤ 2 km'), findsOneWidget);
  });

  testWidgets('shows custom disabled message when offline', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FreePickStatusOverlay(
            count: 0,
            isLoading: false,
            isEnabled: false,
            radiusMeters: 2000,
            disabledMessage: 'Đang offline • Bật online để tìm đơn',
          ),
        ),
      ),
    );

    expect(find.text('Đang offline • Bật online để tìm đơn'), findsOneWidget);
  });

  testWidgets('prioritizes error over disabled state when locked', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FreePickStatusOverlay(
            count: 0,
            isLoading: false,
            isEnabled: false,
            radiusMeters: 2000,
            disabledMessage: 'Đang offline • Bật online để tìm đơn',
            error: 'Tạm khóa nhận đơn mới',
          ),
        ),
      ),
    );

    expect(find.text('Tạm khóa nhận đơn mới'), findsOneWidget);
  });
}
