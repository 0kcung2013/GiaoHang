import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/services/driver_service.dart';
import 'package:giaohang_mobile/features/driver/providers/driver_cold_start_availability.dart';
import 'package:giaohang_mobile/features/driver/screens/home/driver_home_strings.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_cold_start_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  test('first persisted driver state stays offline on cold start', () async {
    final service = _MemoryDriverService(isAvailable: false);
    final container = ProviderContainer(
      overrides: [driverServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(
      driverColdStartAvailabilityProvider('driver-user-1').future,
    );

    expect(service.isAvailable, isFalse);
    expect(service.availabilityWrites, isZero);
  });

  test('reload preserves the online state stored on the server', () async {
    final service = _MemoryDriverService(isAvailable: true);
    final container = ProviderContainer(
      overrides: [driverServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(
      driverColdStartAvailabilityProvider('driver-user-1').future,
    );

    expect(service.isAvailable, isTrue);
    expect(service.availabilityWrites, isZero);
  });

  testWidgets('retry after a cold-start error requests the profile again', (
    tester,
  ) async {
    var profileReads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driverByUserIdProvider('driver').overrideWith((_) async {
            profileReads++;
            if (profileReads == 1) throw StateError('Connection unavailable');
            return null;
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: DriverColdStartGate(
              userId: 'driver',
              child: Text('Nội dung tài xế'),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text(DriverHomeStrings.coldStartErrorTitle), findsOneWidget);
    await tester.tap(find.text(DriverHomeStrings.retryAction));
    await tester.pumpAndSettle();
    expect(profileReads, 2);
    expect(find.text('Nội dung tài xế'), findsOneWidget);
  });
}

class _MemoryDriverService extends DriverService {
  _MemoryDriverService({required this.isAvailable})
    : super(
        client: SupabaseClient('https://example.supabase.co', 'test-anon-key'),
        locationPublisher:
            ({
              required driverProfileId,
              required lat,
              required lng,
              heading,
              speed,
            }) async {},
      );

  bool isAvailable;
  int availabilityWrites = 0;

  @override
  Future<void> updateAvailability(bool value) async {
    availabilityWrites += 1;
    isAvailable = value;
  }

  @override
  Future<DriverModel?> getDriverByUserId(String userId) async {
    return DriverModel(
      id: 'driver-profile-1',
      userId: userId,
      isAvailable: isAvailable,
      updatedAt: DateTime(2026, 8, 25),
      totalDeliveries: 0,
    );
  }
}
