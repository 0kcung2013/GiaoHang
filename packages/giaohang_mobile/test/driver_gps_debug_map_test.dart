import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_gps_debug_map.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_gps_debug_strings.dart';
import 'package:latlong2/latlong.dart';

import 'helpers/utraffic_capture_fonts.dart';
import 'support/return_map_test_tiles.dart';

const _gps = LatLng(10.74845, 106.62089);
const _demo = LatLng(10.8905489, 106.7029642);

Finder _control(String label) => find.byWidgetPredicate(
  (widget) => widget is IconButton && widget.tooltip == label,
  description: label,
);

final _zoomIn = _control(DriverGpsDebugStrings.zoomIn);
final _zoomOut = _control(DriverGpsDebugStrings.zoomOut);
final _fit = _control(DriverGpsDebugStrings.fitPositions);

void main() {
  setUpAll(() async {
    await prepareUtrafficCaptureFonts();
    await ReturnMapTestTiles.prepare();
  });

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('fits distant markers and zoom controls at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final capture = GlobalKey();
      await _pumpMap(tester, capture: capture);

      final camera = _camera(tester);
      _expectVisibleMarkers(tester, [_gps, _demo]);
      expect(find.text(DriverGpsDebugStrings.deviceGps), findsOneWidget);
      expect(find.text(DriverGpsDebugStrings.demoPosition), findsOneWidget);
      expect(find.text(DriverGpsDebugStrings.mapAttribution), findsOneWidget);
      for (final tool in [_zoomIn, _zoomOut, _fit]) {
        final size = tester.getSize(tool);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }

      const directory = String.fromEnvironment('DRIVER_GPS_MAP_CAPTURE_DIR');
      if (directory.isNotEmpty) {
        await tester.runAsync(() async {
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$directory/driver-gps-${size.width.toInt()}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await tester.tap(_zoomIn);
      await tester.pumpAndSettle();
      expect(_camera(tester).zoom, closeTo(camera.zoom + 1, 1e-8));
      await tester.tap(_zoomOut);
      await tester.pumpAndSettle();
      expect(_camera(tester).zoom, closeTo(camera.zoom, 1e-8));

      final map = tester.getRect(find.byType(FlutterMap));
      await tester.dragFrom(
        map.centerLeft + const Offset(40, 0),
        const Offset(80, 0),
      );
      await tester.pumpAndSettle();
      expect(_camera(tester).center, isNot(camera.center));
      await tester.tap(_fit);
      await tester.pumpAndSettle();
      _expectVisibleMarkers(tester, [_gps, _demo]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('zooms with two fingers and refits after demo mode changes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpMap(tester);
    final map = tester.getRect(find.byType(FlutterMap));
    final center = map.center - const Offset(24, 0);
    final zoom = _camera(tester).zoom;
    final left = await tester.startGesture(center - const Offset(22, 0));
    final right = await tester.startGesture(center + const Offset(22, 0));
    await left.moveBy(const Offset(-35, 0));
    await right.moveBy(const Offset(35, 0));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(_camera(tester).zoom, greaterThan(zoom));

    const newDemo = LatLng(10.75, 106.623);
    await _pumpMap(tester, demo: newDemo);
    _expectVisibleMarkers(tester, [_gps, newDemo]);

    await _pumpMap(tester, hasOffset: false);
    expect(_camera(tester).center, _gps);
    expect(find.text(DriverGpsDebugStrings.demoPosition), findsNothing);
    expect(find.byType(PolylineLayer), findsNothing);
    expect(find.byTooltip(DriverGpsDebugStrings.centerGps), findsOneWidget);

    final controller = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    controller.move(_gps, 19);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(_zoomIn).onPressed, isNull);
    controller.move(_gps, 2);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(_zoomOut).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpMap(
  WidgetTester tester, {
  LatLng demo = _demo,
  bool hasOffset = true,
  GlobalKey? capture,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: tester.view.physicalSize,
          textScaler: const TextScaler.linear(1.6),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: RepaintBoundary(
              key: capture,
              child: DriverGpsDebugMap(
                gpsPosition: _gps,
                demoPosition: demo,
                hasOffset: hasOffset,
                tileProvider: ReturnMapTestTiles(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

MapCamera _camera(WidgetTester tester) =>
    MapCamera.of(tester.element(find.byType(MarkerLayer)));

void _expectVisibleMarkers(WidgetTester tester, List<LatLng> positions) {
  final camera = _camera(tester);
  final rect = tester.getRect(find.byType(FlutterMap));
  final controlLeft = tester.getTopLeft(_zoomIn).dx - rect.left;
  final attributionTop =
      tester.getTopLeft(find.text(DriverGpsDebugStrings.mapAttribution)).dy -
      rect.top;
  for (final position in positions) {
    final point = camera.latLngToScreenPoint(position);
    expect(point.x, inInclusiveRange(18, controlLeft - 18));
    expect(point.y, inInclusiveRange(18, attributionTop - 18));
  }
}
