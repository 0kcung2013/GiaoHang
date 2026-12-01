import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/services/reverse_geocoding_service.dart';
import 'package:giaohang_mobile/core/widgets/delivery_stop_marker.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/utils/address_search_service.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/destination_picker_screen.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences_strings.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/widgets/destination_picker_footer.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/widgets/destination_route_map.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_stitch_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

import 'helpers/utraffic_capture_fonts.dart';
import 'support/return_map_test_tiles.dart';

void main() {
  setUpAll(() async {
    await prepareUtrafficCaptureFonts();
    await ReturnMapTestTiles.prepare();
  });

  testWidgets(
    'map fills the picker and tapping pins a point at the same zoom',
    (tester) async {
      _setViewport(tester, const Size(390, 844));
      DispatchDestination? picked;
      final reply = Completer<http.Response>();
      Uri? addressRequest;
      final service = ReverseGeocodingService(
        client: MockClient((request) {
          addressRequest = request.url;
          return reply.future;
        }),
      );
      addTearDown(service.dispose);
      await tester.pumpWidget(
        _app(geocodingService: service, onPick: (value) => picked = value),
      );
      await tester.tap(find.text('Mở bản đồ'));
      await tester.pumpAndSettle();

      final map = find.byType(FlutterMap);
      expect(tester.getSize(map).width, 390);
      expect(tester.getSize(map).height, greaterThan(500));
      expect(_confirmButton(tester).onPressed, isNull);

      final controller = tester.widget<FlutterMap>(map).mapController!;
      final beforeZoom = controller.camera.zoom;
      await tester.tap(find.byTooltip(DispatchPreferencesStrings.zoomIn));
      await tester.pumpAndSettle();
      expect(controller.camera.zoom, beforeZoom + 1);

      final center = controller.camera.center;
      await tester.tapAt(tester.getCenter(map) + const Offset(-70, 30));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      final selection = tester
          .widget<DestinationRouteMap>(find.byType(DestinationRouteMap))
          .destination;
      expect(selection, allOf(isNotNull, isNot(center)));
      expect(find.byType(DeliveryStopMarker), findsOneWidget);
      expect(controller.camera.center, center);
      expect(controller.camera.zoom, beforeZoom + 1);
      expect(
        find.text(DispatchPreferencesStrings.resolvingDestination),
        findsOneWidget,
      );
      expect(_confirmButton(tester).onPressed, isNull);

      await tester.pump(const Duration(seconds: 1));
      expect(
        addressRequest?.queryParameters['lat'],
        selection!.latitude.toString(),
      );
      expect(
        addressRequest?.queryParameters['lon'],
        selection.longitude.toString(),
      );
      reply.complete(_addressResponse('Công viên Phú An'));
      await tester.pumpAndSettle();

      const destinationLabel =
          'Công viên Phú An, Đường Số 1, Thành phố Hồ Chí Minh';
      expect(find.text(destinationLabel), findsOneWidget);
      expect(_confirmButton(tester).onPressed, isNotNull);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(picked?.point, selection);
      expect(picked?.label, destinationLabel);
      expect(
        find.byType(DestinationPickerScreen, skipOffstage: false),
        findsNothing,
      );
    },
  );

  testWidgets('stale address replies cannot overwrite a newer unnamed pin', (
    tester,
  ) async {
    final firstReply = Completer<http.Response>();
    final secondReply = Completer<http.Response>();
    var requests = 0;
    final service = ReverseGeocodingService(
      client: MockClient((_) {
        requests++;
        return requests == 1 ? firstReply.future : secondReply.future;
      }),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(_app(geocodingService: service));
    await tester.tap(find.text('Mở bản đồ'));
    await tester.pumpAndSettle();

    final map = find.byType(FlutterMap);
    await tester.tapAt(tester.getCenter(map) + const Offset(-75, -45));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    expect(requests, 1);

    await tester.tapAt(tester.getCenter(map) + const Offset(60, 55));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    expect(requests, 2);
    secondReply.complete(http.Response('', 404));
    await tester.pumpAndSettle();
    expect(
      find.text(DispatchPreferencesStrings.pinnedDestination),
      findsOneWidget,
    );
    expect(_confirmButton(tester).onPressed, isNotNull);

    firstReply.complete(_addressResponse('Địa điểm cũ'));
    await tester.pumpAndSettle();
    expect(
      find.text(DispatchPreferencesStrings.pinnedDestination),
      findsOneWidget,
    );
    expect(find.textContaining('Địa điểm cũ'), findsNothing);
  });

  testWidgets('vehicle and locate control identify the origin separately', (
    tester,
  ) async {
    const origin = LatLng(10.921, 106.696);
    await tester.pumpWidget(_app(origin: origin));
    await tester.tap(find.text('Mở bản đồ'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('driver-vehicle-marker')), findsOneWidget);
    expect(find.byType(DeliveryStopMarker), findsNothing);

    final map = find.byType(FlutterMap);
    final controller = tester.widget<FlutterMap>(map).mapController!;
    await tester.drag(map, const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(controller.camera.center, isNot(origin));

    await tester.tap(find.byTooltip(DispatchPreferencesStrings.recenterMap));
    await tester.pumpAndSettle();
    expect(controller.camera.center, origin);
    expect(_confirmButton(tester).onPressed, isNull);
  });

  testWidgets('search overlays the map and centers the selected result', (
    tester,
  ) async {
    _setViewport(tester, const Size(390, 844));
    final reply = Completer<http.Response>();
    final service = AddressSearchService(
      client: MockClient((_) => reply.future),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(_app(searchService: service));
    await tester.tap(find.text('Mở bản đồ'));
    await tester.pumpAndSettle();
    final map = find.byType(FlutterMap);
    final mapSize = tester.getSize(map);
    await tester.enterText(find.byType(TextField), 'Chợ Bình Nhâm');
    await tester.tap(find.byTooltip(DispatchPreferencesStrings.searchAction));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    reply.complete(
      http.Response(
        jsonEncode({
          'features': [
            {
              'geometry': {
                'coordinates': [106.695, 10.921],
              },
              'properties': {
                'name': 'Chợ Bình Nhâm',
                'city': 'Thành phố Hồ Chí Minh',
              },
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(map), mapSize);
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();

    final controller = tester.widget<FlutterMap>(map).mapController!;
    expect(controller.camera.center, const LatLng(10.921, 106.695));
    expect(find.byType(DeliveryStopMarker), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DestinationPickerFooter),
        matching: find.textContaining('Chợ Bình Nhâm'),
      ),
      findsOneWidget,
    );
    expect(_confirmButton(tester).onPressed, isNotNull);

    if (Platform.environment['CAPTURE_DESTINATION_PICKER'] == '1') {
      await _capture(tester);
    }
  });

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('large text and keyboard fit the picker at $size', (
      tester,
    ) async {
      _setViewport(tester, size);
      await tester.pumpWidget(_app(scale: 1.6));
      await tester.tap(find.text('Mở bản đồ'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_confirmButton(tester).onPressed, isNull);

      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
    });
  }
}

Widget _app({
  LatLng? origin,
  AddressSearchService? searchService,
  ReverseGeocodingService? geocodingService,
  ValueChanged<DispatchDestination?>? onPick,
  double scale = 1,
}) => MaterialApp(
  theme: DriverStitchTheme.build(),
  builder: (context, child) => RepaintBoundary(
    key: const Key('destination-picker-capture'),
    child: MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
  ),
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          final picked = await Navigator.push<DispatchDestination>(
            context,
            MaterialPageRoute(
              builder: (_) => DestinationPickerScreen(
                origin: origin,
                loadRecentDestinations: () async => const [],
                searchService: searchService,
                geocodingService: geocodingService,
                tileProvider: ReturnMapTestTiles(),
              ),
            ),
          );
          onPick?.call(picked);
        },
        child: const Text('Mở bản đồ'),
      ),
    ),
  ),
);

FilledButton _confirmButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

http.Response _addressResponse(String name) => http.Response(
  jsonEncode({
    'name': name,
    'address': {'road': 'Đường Số 1', 'city': 'Thành phố Hồ Chí Minh'},
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('destination-picker-capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('../../.tmp/driver_destination_picker.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(png!.buffer.asUint8List());
  });
}
