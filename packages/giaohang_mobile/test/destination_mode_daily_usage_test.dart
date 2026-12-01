import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/destination_history_store.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/destination_picker_screen.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/destination_usage.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences_providers.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences_screen.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences_strings.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/utraffic_capture_fonts.dart';

DestinationUsage usage(int used, {bool afterMidnight = false}) =>
    DestinationUsage(
      usedToday: used,
      dailyLimit: 2,
      serverNow: DateTime.parse(
        afterMidnight ? '2026-11-20T17:00:01Z' : '2026-11-20T16:59:58Z',
      ),
      resetsAt: DateTime.parse(
        afterMidnight ? '2026-11-21T17:00:00Z' : '2026-11-20T17:00:00Z',
      ),
    );

class _UsageRepository extends DispatchPreferencesRepository {
  _UsageRepository(super.client);
  DispatchPreferences? saved;
  DestinationUsage value = usage(1);
  bool failQuota = false;
  bool failLoad = false;
  int reads = 0;
  int writes = 0;
  Completer<DestinationUsage>? pending;

  @override
  Future<DestinationUsage> loadDestinationUsage() async {
    reads++;
    if (failLoad) throw Exception('Network unavailable');
    return pending?.future ?? value;
  }

  @override
  Future<void> save(DispatchPreferences preferences) async {
    writes++;
    if (failQuota && preferences.mode == DispatchMode.destination) {
      throw const PostgrestException(
        message: 'DESTINATION_DAILY_LIMIT_REACHED',
      );
    }
    saved = preferences;
  }
}

Widget _screen(
  _UsageRepository repository, {
  GlobalKey? boundary,
  double textScale = 1.6,
}) => ProviderScope(
  overrides: [
    dispatchPreferencesRepositoryProvider.overrideWithValue(repository),
    driverByUserIdProvider('driver').overrideWith((ref) async => null),
  ],
  child: RepaintBoundary(
    key: boundary,
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: DispatchPreferencesScreen(
        userId: 'driver',
        initial: DispatchPreferences(
          mode: DispatchMode.destination,
          destination: const LatLng(11.08, 106.6),
          destinationLabel: 'Nhà',
          expiresAt: DateTime.now().add(const Duration(hours: 8)),
        ),
      ),
    ),
  ),
);

void main() {
  late SupabaseClient client;
  setUpAll(prepareUtrafficCaptureFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDownAll(() => client.dispose());

  testWidgets(
    'reuses destination history and confirms a successful mode save',
    (tester) async {
      final repository = _UsageRepository(client)..failQuota = true;
      final history = DestinationHistoryStore();
      const previous = DispatchDestination(
        LatLng(10.921, 106.695),
        'Chợ Bình Nhâm',
      );
      const latest = DispatchDestination(LatLng(11.08, 106.6), 'Nhà');
      await history.record('driver', previous);
      await history.record('driver', latest);
      await tester.pumpWidget(_screen(repository, textScale: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nhà'));
      await tester.pumpAndSettle();
      expect(find.byType(DestinationPickerScreen), findsOneWidget);

      await tester.tap(
        find.byTooltip(DispatchPreferencesStrings.recentDestinations),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(DispatchPreferencesStrings.recentDestinations),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ListTile, previous.label));
      await tester.pumpAndSettle();
      expect(find.byType(DestinationPickerScreen), findsOneWidget);
      expect(find.text(previous.label), findsOneWidget);
      await tester.tap(
        find.text(DispatchPreferencesStrings.confirmDestination),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DestinationPickerScreen), findsNothing);
      expect(repository.writes, 0);
      expect(find.text(previous.label), findsOneWidget);

      final saveMode = find.text(DispatchPreferencesStrings.save);
      final savedMessage = find.text(
        DispatchPreferencesStrings.savedMode(
          DispatchPreferencesStrings.destination,
        ),
      );
      await tester.tap(saveMode);
      await tester.pumpAndSettle();
      expect(
        find.text(DispatchPreferencesStrings.dailyLimitReached),
        findsOneWidget,
      );
      expect(savedMessage, findsNothing);
      expect(repository.saved, isNull);
      expect((await history.load('driver')).first.label, latest.label);

      repository.failQuota = false;
      await tester.tap(saveMode);
      await tester.pumpAndSettle();
      expect(repository.saved?.mode, DispatchMode.destination);
      expect(repository.saved?.destination, previous.point);
      expect(repository.saved?.destinationLabel, previous.label);
      expect((await history.load('driver')).map((entry) => entry.label), [
        previous.label,
        latest.label,
      ]);
      expect(savedMessage, findsOneWidget);
      expect(repository.writes, 2);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'destination quota is readable and save stays usable at $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final repository = _UsageRepository(client);

        final boundary = GlobalKey();
        await tester.pumpWidget(
          _screen(
            repository,
            boundary: boundary,
            textScale: size.width == 390 ? 1 : 1.6,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Còn 1/2 lượt hôm nay'), findsOneWidget);
        expect(
          find.text(DispatchPreferencesStrings.destinationSession),
          findsNothing,
        );
        expect(
          find.text(DispatchPreferencesStrings.destinationHint),
          findsNothing,
        );
        expect(find.text(DispatchPreferencesStrings.pickupThree), findsNothing);
        expect(
          find.text(DispatchPreferencesStrings.newOffersOnly),
          findsNothing,
        );
        await tester.ensureVisible(find.text('Còn 1/2 lượt hôm nay'));
        await tester.pumpAndSettle();
        expect(find.text(DispatchPreferencesStrings.usageReset), findsNothing);
        expect(tester.takeException(), isNull);
        if (size.width == 390) {
          await tester.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              '../../artifacts/driver_destination_quota_390.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(find.text(DispatchPreferencesStrings.save));
        await tester.pumpAndSettle();
        expect(repository.saved?.mode, DispatchMode.destination);
      },
    );
  }

  testWidgets(
    'visible quota refreshes at server midnight and lifecycle resume',
    (tester) async {
      final repository = _UsageRepository(client)..value = usage(2);

      await tester.pumpWidget(_screen(repository));
      await tester.pumpAndSettle();
      expect(find.text('Còn 0/2 lượt hôm nay'), findsOneWidget);
      repository.value = usage(0, afterMidnight: true);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Còn 2/2 lượt hôm nay'), findsOneWidget);
      expect(repository.reads, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      repository.value = usage(1, afterMidnight: true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Còn 1/2 lượt hôm nay'), findsOneWidget);
    },
  );

  testWidgets('exhausted quota has a specific error and allows ending mode', (
    tester,
  ) async {
    final repository = _UsageRepository(client)
      ..value = usage(2, afterMidnight: true)
      ..failQuota = true;

    await tester.pumpWidget(_screen(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text(DispatchPreferencesStrings.save));
    await tester.pumpAndSettle();
    expect(
      find.text(DispatchPreferencesStrings.dailyLimitReached),
      findsOneWidget,
    );
    expect(repository.saved, isNull);
    await tester.scrollUntilVisible(
      find.text(DispatchPreferencesStrings.end),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(DispatchPreferencesStrings.end));
    await tester.pumpAndSettle();
    expect(repository.saved?.mode, DispatchMode.nearby);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quota network failure can be retried without changing mode', (
    tester,
  ) async {
    final repository = _UsageRepository(client)..failLoad = true;

    await tester.pumpWidget(_screen(repository));
    await tester.pumpAndSettle();
    expect(find.text(DispatchPreferencesStrings.usageError), findsOneWidget);
    repository.failLoad = false;
    await tester.ensureVisible(
      find.byTooltip(DispatchPreferencesStrings.retry),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(DispatchPreferencesStrings.retry));
    await tester.pumpAndSettle();
    expect(find.text('Còn 1/2 lượt hôm nay'), findsOneWidget);
    expect(repository.saved, isNull);
  });

  testWidgets(
    'leaving during a quota request does not leave a midnight timer',
    (tester) async {
      final pending = Completer<DestinationUsage>();
      final repository = _UsageRepository(client)..pending = pending;

      await tester.pumpWidget(_screen(repository));
      await tester.pump();
      expect(
        find.text(DispatchPreferencesStrings.usageLoading),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      pending.complete(usage(1));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
