import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/support_digital_twin/support_digital_twin_screen.dart';
import 'package:operations_web/features/support_digital_twin/twin_frame_stub.dart';

void main() {
  testWidgets('SupportDigitalTwinScreen mounts TwinFrame in commandCenter mode', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: SupportDigitalTwinScreen()));
    await tester.pumpAndSettle();

    final frame = tester.widget<TwinFrame>(find.byType(TwinFrame));
    expect(frame.commandCenter, isTrue);
    expect(find.textContaining('Trung tâm điều hành CSKH'), findsOneWidget);
  });

  test('Command Center assets enforce real RPC, empty states, and PII safety', () {
    final html = File('web/digital_twin/command_center.html').readAsStringSync();
    final js = File('web/digital_twin/command_center.js').readAsStringSync();
    final mapJs = File(
      'web/digital_twin/command_center_map.js',
    ).readAsStringSync();
    final charts = File(
      'web/digital_twin/command_center_charts.js',
    ).readAsStringSync();
    final webFrame = File(
      'lib/features/support_digital_twin/twin_frame_web.dart',
    ).readAsStringSync();

    // Real RPC & Realtime wiring
    expect(webFrame, contains("'support_dashboard_snapshot'"));
    expect(webFrame, contains('digital_twin/command_center.html'));
    expect(webFrame, contains("'orders'"));
    expect(webFrame, contains("'support_tickets'"));
    expect(webFrame, contains("'risk_reports'"));
    expect(webFrame, contains("'case_messages'"));

    // Mandatory empty states & single-value donut fallback & non-CSAT notice
    expect(html, contains('Chưa có dữ liệu trong kỳ này'));
    expect(html, contains('id="donutSingleCard"'));
    expect(html, contains('không phải CSAT nhân viên CSKH'));
    expect(html, contains('data-range="all" aria-pressed="true"'));
    expect(charts, contains('donutSingleCard'));
    expect(js, contains('live_open_human_tickets'));

    // Province selector, administrative boundary map & zoom camera preservation
    expect(html, contains('id="provinceSelect"'));
    expect(html, contains('id="mapSelectionBadge"'));
    expect(html, contains('id="btnMapBasemap"'));
    expect(html, contains('command_center_tiles.js'));
    expect(js, contains('renderProvinceSelect'));
    expect(js, contains('selectZone'));
    expect(js, contains('setStreetBasemap'));
    expect(mapJs, contains('const changed = zoneIndex !== selectedZone;'));
    expect(mapJs, contains('vietnamBaseScale * 0.45'));
    expect(mapJs, contains('drawAdministrativeLabels'));
    expect(mapJs, contains('GEO.land'));
    expect(mapJs, contains('findPinAt'));
    expect(mapJs, contains('onSelectCluster'));
    expect(js, contains('openClusterDrawer'));
    expect(js, contains('order_detail'));
    expect(html, contains('command_center_order_drawer.js'));
    expect(webFrame, contains("case 'order_detail':"));
    expect(html, contains('id="ccSearchInput"'));
    expect(html, contains('command_center_search.js'));
    expect(js, contains('createCommandCenterSearch'));
    expect(webFrame, contains("case 'search_orders':"));

    // Isolated 3D province mode + 6-KPI & multi-chart provincial analytics
    expect(html, contains('id="kpiActiveDrivers"'));
    expect(html, contains('id="kpiOnTimeRate"'));
    expect(html, contains('id="comboPeakChart"'));
    expect(html, contains('id="radarQualityCanvas"'));
    expect(html, contains('id="gaugeSlaCanvas"'));
    expect(html, contains('id="gaugeFleetCanvas"'));
    expect(charts, contains('renderComboPeak'));
    expect(charts, contains('renderRadarAndGauges'));
    expect(mapJs, contains('drawSelectedProvince3D'));
    expect(mapJs, contains('drawIsolatedInsets'));
    expect(mapJs, contains('neighborAlpha'));
    expect(js, contains('computeScopedBundle'));
    expect(js, contains('applyAnalyticsScope'));

    // PII columns must not appear in overview table header
    final theadMatch = RegExp(
      r'<thead>[\s\S]*?</thead>',
    ).firstMatch(html)?.group(0);
    expect(theadMatch, isNotNull);
    expect(theadMatch, isNot(contains('SĐT')));
    expect(theadMatch, isNot(contains('Email')));
    expect(theadMatch, isNot(contains('Địa chỉ chi tiết')));
  });
}
