import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/admin/constants/admin_twin_strings.dart';
import 'package:operations_web/features/admin/data/admin_twin_repository.dart';
import 'package:operations_web/features/admin/models/admin_section.dart';
import 'package:operations_web/features/admin/models/admin_twin_snapshot.dart';
import 'package:operations_web/features/admin/models/vietnam_province_models.dart';
import 'package:operations_web/features/admin/screens/dashboard/admin_dashboard_screen.dart';
import 'package:operations_web/features/admin/widgets/twin/map/vietnam_3d_map_painter.dart';
import 'helpers/admin_test_fixtures.dart';

class _TestTiles extends TileProvider {
  @override
  ImageProvider getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) => MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAIAAADTED8xAAACwUlEQVR4nO3TsQkAIADAMPX/awXB0TMcmlzQpXOfO6Bq/Q6AnwxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgDQDkGYA0gxAmgFIMwBpBiDNAKQZgFH2AIjYBN8uQWF/AAAAAElFTkSuQmCC',
    ),
  );
}

class _FakeAdminTwinRepository implements AdminTwinRepository {
  bool fail = false;
  Completer<void>? pending;
  final ranges = <String>[];
  final _changes = StreamController<AdminTwinSignal>.broadcast();
  AdminTwinSnapshot snapshot = _sampleSnapshot();

  @override
  Future<AdminTwinSnapshot> fetch(String range) async {
    ranges.add(range);
    if (pending case final request?) await request.future;
    if (fail) throw Exception('offline');
    return AdminTwinSnapshot(
      generatedAt: snapshot.generatedAt,
      range: range,
      totalOrders: snapshot.totalOrders,
      deliveredCount: snapshot.deliveredCount,
      cancelledCount: snapshot.cancelledCount,
      returnedCount: snapshot.returnedCount,
      successRatePct: snapshot.successRatePct,
      deliveredLateCount: snapshot.deliveredLateCount,
      activeOverdueOrders: snapshot.activeOverdueOrders,
      liveOpenHumanTickets: snapshot.liveOpenHumanTickets,
      liveOverdueHumanTickets: snapshot.liveOverdueHumanTickets,
      avgHumanFrtMin: snapshot.avgHumanFrtMin,
      approvedDrivers: snapshot.approvedDrivers,
      onlineDrivers: snapshot.onlineDrivers,
      readyDrivers: snapshot.readyDrivers,
      businessCustomers: snapshot.businessCustomers,
      supportStaff: snapshot.supportStaff,
      waitingPickup: snapshot.waitingPickup,
      inProgress: snapshot.inProgress,
      lateOrders: snapshot.lateOrders,
      cancelledReturned: snapshot.cancelledReturned,
      hourly: snapshot.hourly,
      payments: snapshot.payments,
      vehicles: snapshot.vehicles,
      riskCategories: snapshot.riskCategories,
      topCargo: snapshot.topCargo,
      avgRating: snapshot.avgRating,
      totalReviews: snapshot.totalReviews,
      lowRatingReviews: snapshot.lowRatingReviews,
      pendingReviewCases: snapshot.pendingReviewCases,
      points: snapshot.points,
      feed: snapshot.feed,
      alerts: snapshot.alerts,
      supportCases: snapshot.supportCases,
      riskCases: snapshot.riskCases,
      revenue: snapshot.revenue,
    );
  }

  @override
  Stream<AdminTwinSignal> changes() => _changes.stream;
}

AdminTwinSnapshot _sampleSnapshot() => AdminTwinSnapshot.fromJson(
  {
    'meta': {'generated_at': '2026-11-28T03:40:00Z', 'range': 'all'},
    'kpis': {
      'total_orders': 236,
      'delivered_count': 113,
      'cancelled_count': 100,
      'returned_count': 13,
      'success_rate_pct': 50.0,
      'delivered_late_count': 14,
      'active_overdue_orders': 1,
      'live_open_human_tickets': 2,
      'live_overdue_human_tickets': 1,
      'avg_human_frt_min': 12.5,
    },
    'overview': {
      'approved_drivers': 4,
      'online_drivers': 2,
      'ready_drivers_3m': 1,
      'business_customers': 2,
      'support_staff': 1,
    },
    'status_counts': {
      'waiting_pickup': 10,
      'in_progress': 4,
      'late': 14,
      'cancelled_returned': 113,
    },
    'hourly': [
      for (var h = 0; h < 24; h++)
        {'hour': h, 'orders': h == 9 ? 18 : 2, 'human_tickets': h == 9 ? 3 : 0},
    ],
    'donuts': {
      'payments': [
        {'key': 'cod:cash', 'count': 211},
        {'key': 'prepaid:wallet', 'count': 21},
      ],
      'vehicles': [
        {'key': 'Xe máy', 'count': 4},
      ],
      'risk_categories': [
        {'key': 'contact_issue', 'count': 22},
      ],
    },
    'top_cargo': [
      {'key': 'food', 'count': 185},
      {'key': 'parcel', 'count': 16},
    ],
    'reviews_summary': {
      'avg_rating': 4.35,
      'total_reviews': 40,
      'low_rating_1_3': 4,
      'pending_review_cases': 2,
    },
    'map_data': {
      'orders': [
        {
          'id': 'o1',
          'code': 'GH-236',
          'status': 'delivering',
          'lat': 10.7769,
          'lng': 106.7009,
          'late': true,
        },
        {'id': 'o-zero', 'code': 'GH-0', 'lat': 0.0, 'lng': 0.0},
      ],
      'drivers': [
        {
          'id': 'd1',
          'code': 'TX-8078',
          'lat': 10.78,
          'lng': 106.69,
          'busy': false,
        },
      ],
      'tickets': [
        {
          'id': 't1',
          'code': 'GH-236',
          'lat': 10.77,
          'lng': 106.68,
          'overdue': true,
        },
      ],
    },
    'realtime_feed': [
      {
        'kind': 'order',
        'id': 'o1',
        'code': 'GH-236',
        'status': 'delivering',
        'title': 'food',
        'at': '2026-11-28T03:35:00Z',
        'sla_overdue': false,
      },
    ],
    'alerts': [
      {
        'type': 'ticket_sla_overdue',
        'severity': 'critical',
        'code': 'GH-236',
        'message': 'Hồ sơ CSKH quá hạn SLA: Giao trễ',
        'at': '2026-11-28T03:30:00Z',
        'is_auto': false,
      },
    ],
  },
  cases: {
    'support': {
      'active': 2,
      'unassigned': 1,
      'sla_overdue': 1,
      'waiting_admin': 1,
    },
    'risk': {'active': 1, 'critical_active': 1, 'waiting_admin': 0},
  },
  stats: {'total_revenue': 6439565},
);

void main() {
  setUpAll(loadAdminTestFonts);

  test(
    'AdminTwinSnapshot parses all sections, filters invalid coords and keeps null when omitted',
    () {
      final snap = _sampleSnapshot();
      expect(snap.totalOrders, 236);
      expect(snap.revenue, 6439565);
      expect(snap.supportCases?.unassigned, 1);
      expect(snap.riskCases?.criticalActive, 1);
      expect(snap.points.length, 3); // (0,0) filtered out
      expect(snap.hourly.length, 24);

      final partial = AdminTwinSnapshot.fromJson(const {});
      expect(partial.totalOrders, isNull);
      expect(partial.revenue, isNull);
      expect(partial.supportCases, isNull);

      // Far-future sentinel order_expiring alerts (e.g. 2099 demo orders) must
      // not render 38-million-minute countdowns or negative "vừa xong" timestamps.
      final farFuture = AdminTwinSnapshot.fromJson({
        'meta': {'generated_at': '2026-11-28T03:40:00Z', 'range': 'all'},
        'alerts': [
          {
            'type': 'order_expiring',
            'severity': 'warning',
            'code': 'GH-DEMO-FP-02',
            'message': 'Đơn chờ tìm tài xế còn 38445446 phút',
            'at': '2099-12-31T23:59:59Z',
            'is_auto': false,
          },
        ],
      });
      expect(farFuture.alerts.single.message, isNot(contains('38445446')));
      expect(farFuture.alerts.single.severity, 'info');
      expect(
        AdminTwinStrings.ago(farFuture.alerts.single.at, farFuture.generatedAt),
        'Chưa giới hạn',
      );
      expect(AdminTwinStrings.statusLabel('delivered'), 'Đã giao');
      expect(AdminTwinStrings.statusLabel('pending'), 'Chờ xác nhận');
    },
  );

  testWidgets(
    'Admin Digital Twin renders 4D stage, map, charts, feeds and navigates on tap',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1080);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final adminRepo = FakeAdminRepository();
      final twinRepo = _FakeAdminTwinRepository();
      AdminSection? navigated;

      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: adminRepo,
            twinRepository: twinRepo,
            tileProvider: _TestTiles(),
            onNavigate: (s) => navigated = s,
            onProfileChanges: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AdminTwinStrings.bannerSubtitle), findsOneWidget);
      expect(find.text(AdminTwinStrings.mapTitle), findsOneWidget);
      expect(find.text(AdminTwinStrings.hourlyTitle), findsOneWidget);
      expect(find.text(AdminTwinStrings.statusTitle), findsOneWidget);
      // Switch time range pill at top
      await tester.tap(find.byKey(const ValueKey('admin-twin-range-7d')));
      await tester.pumpAndSettle();
      expect(twinRepo.ranges.last, '7d');

      final listScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text(AdminTwinStrings.stageBadge),
        300,
        scrollable: listScrollable,
      );
      expect(find.text(AdminTwinStrings.stageBadge), findsOneWidget);
      expect(find.byKey(const Key('admin-twin-node-orders')), findsOneWidget);
      expect(find.byKey(const Key('admin-twin-node-fleet')), findsOneWidget);
      expect(
        find.byKey(const Key('admin-twin-node-customers')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('admin-twin-node-finance')), findsOneWidget);
      expect(find.byKey(const Key('admin-twin-node-cases')), findsOneWidget);
      expect(find.byKey(const Key('admin-twin-node-reviews')), findsOneWidget);

      // Tap a 4D subsystem node -> navigates to corresponding admin section
      await tester.ensureVisible(
        find.byKey(const Key('admin-twin-node-finance')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-twin-node-finance')));
      await tester.pumpAndSettle();
      expect(navigated, AdminSection.transactions);

      await tester.scrollUntilVisible(
        find.text(AdminTwinStrings.alertsTitle),
        300,
        scrollable: listScrollable,
      );
      expect(find.text(AdminTwinStrings.alertsTitle), findsOneWidget);
      expect(find.text(AdminTwinStrings.feedTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Admin Digital Twin adapts cleanly on 320x568 with 160 percent text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final adminRepo = FakeAdminRepository();
      final twinRepo = _FakeAdminTwinRepository();

      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: adminRepo,
            twinRepository: twinRepo,
            tileProvider: _TestTiles(),
            onNavigate: (_) {},
            onProfileChanges: () {},
          ),
          scale: 1.6,
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(AdminTwinStrings.stageBadge),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(AdminTwinStrings.stageBadge), findsOneWidget);
      expect(find.byKey(const Key('admin-twin-node-orders')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'twin load failure preserves decision queue and shows notice without fake zeroes',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final adminRepo = FakeAdminRepository();
      final twinRepo = _FakeAdminTwinRepository()..fail = true;

      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: adminRepo,
            twinRepository: twinRepo,
            onNavigate: (_) {},
            onProfileChanges: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AdminTwinStrings.failed), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-decision-kyc')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'VietnamProvinceSpatialIndex maps coordinates to 34 official provinces and aggregates stats',
    () {
      expect(
        VietnamProvinceSpatialIndex.findProvinceAt(105.848, 21.03)?.name,
        'Hà Nội',
      );
      expect(
        VietnamProvinceSpatialIndex.findProvinceAt(106.7009, 10.7769)?.name,
        'TP. Hồ Chí Minh',
      );
      expect(
        VietnamProvinceSpatialIndex.findProvinceAt(108.221, 16.061)?.name,
        'Đà Nẵng',
      );

      final stats = VietnamProvinceSpatialIndex.aggregate(_sampleSnapshot());
      expect(stats.length, 34);
      final hcm = stats['79']!;
      expect(hcm.geo.name, 'TP. Hồ Chí Minh');
      expect(hcm.orderCount, 1);
      expect(hcm.lateOrders, 1);
      expect(hcm.driverCount, 1);
      expect(hcm.ticketCount, 1);
      expect(hcm.overdueTickets, 1);
    },
  );

  testWidgets(
    'a realtime operation updates silently and does not fetch governance totals',
    (tester) async {
      final admin = FakeAdminRepository();
      final twin = _FakeAdminTwinRepository();
      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: admin,
            twinRepository: twin,
            onNavigate: (_) {},
            onProfileChanges: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final request = Completer<void>();
      twin.pending = request;
      for (var i = 0; i < 3; i++) {
        twin._changes.add(AdminTwinSignal.operations);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2500));

      expect(twin.ranges, ['all', 'all']);
      expect(admin.snapshotReads, 1);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      twin._changes.add(AdminTwinSignal.operations);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(twin.ranges, ['all', 'all']);
      request.complete();
      twin.pending = null;
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
      expect(twin.ranges, ['all', 'all', 'all']);
      expect(admin.snapshotReads, 1);

      twin._changes.add(AdminTwinSignal.connected);
      await tester.pumpAndSettle();
      final status = find.byKey(const ValueKey('admin-overview-live-status'));
      expect(
        find.descendant(of: status, matching: find.text(AdminTwinStrings.live)),
        findsOneWidget,
      );
      twin._changes.add(AdminTwinSignal.disconnected);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: status,
          matching: find.text(AdminTwinStrings.retrying),
        ),
        findsOneWidget,
      );
      expect(find.text(AdminTwinStrings.retry), findsOneWidget);
      expect(find.text(AdminTwinStrings.mapTitle), findsOneWidget);
    },
  );

  testWidgets(
    'map hover changes province feedback without rebuilding the base map',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: FakeAdminRepository(),
            twinRepository: _FakeAdminTwinRepository(),
            onNavigate: (_) {},
            onProfileChanges: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final canvas = find.byKey(const ValueKey('vietnam-3d-map-canvas'));
      final paint = find.descendant(
        of: canvas,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is Vietnam3DMapPainter,
        ),
      );
      final original =
          tester.widget<CustomPaint>(paint).painter! as Vietnam3DMapPainter;
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(1, 1));
      final origin = tester.getTopLeft(canvas);
      await mouse.moveTo(origin + original.projection.project(105.848, 21.03));
      await tester.pump();
      expect(find.text('Hà Nội'), findsOneWidget);
      expect(tester.widget<CustomPaint>(paint).painter, same(original));
      await mouse.removePointer();
      await tester.pump();
      expect(find.text('Hà Nội'), findsNothing);
    },
  );

  testWidgets(
    'clicking a province focuses it with telemetry card and returns to nationwide view',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1080);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: FakeAdminRepository(),
            twinRepository: _FakeAdminTwinRepository(),
            tileProvider: _TestTiles(),
            onNavigate: (_) {},
            onProfileChanges: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bấm vào điểm nóng TP. Hồ Chí Minh trên bản đồ 3D
      final hcmChip = find.byKey(const ValueKey('vietnam-hotspot-79'));
      expect(hcmChip, findsOneWidget);
      await tester.tap(hcmChip);
      await tester.pumpAndSettle();

      expect(find.text('TỈNH ĐANG CHỌN: TP. HỒ CHÍ MINH'), findsOneWidget);
      expect(find.text('HOẠT ĐỘNG TẠI TP. HỒ CHÍ MINH'), findsOneWidget);
      // Dải 6 KPI tổng quan & đủ 7 khối biểu đồ phân tích đa chiều của tỉnh
      expect(find.text('TỔNG VẬN ĐƠN TỈNH'), findsOneWidget);
      expect(find.text('BIỂU ĐỒ CƠ CẤU'), findsOneWidget);
      expect(find.text('RADAR CHẤT LƯỢNG & CỤM NÓNG'), findsOneWidget);
      expect(find.text('ĐỒNG HỒ HIỆU SUẤT & CẢNH BÁO'), findsOneWidget);
      expect(find.text('BIẾN ĐỘNG VẬN ĐƠN THEO KHUNG GIỜ'), findsOneWidget);
      expect(find.text(AdminTwinStrings.cargoTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey('vietnam-map-mini-national')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('admin-overview-back-national')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('vietnam-hotspot-79')), findsNothing);

      // Chuyển tab trên biểu đồ Donut cơ cấu của tỉnh
      await tester.tap(find.text('Đội xe'));
      await tester.pumpAndSettle();
      expect(find.text('Xe máy'), findsOneWidget);

      final focused =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is CustomPaint &&
                          widget.painter is Vietnam3DMapPainter,
                    ),
                  )
                  .painter!
              as Vietnam3DMapPainter;
      expect(focused.pathCache.provincePaths.keys, ['79']);
      await tester.tap(find.byKey(const ValueKey('vietnam-map-toggle-extent')));
      await tester.pumpAndSettle();
      final full =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is CustomPaint &&
                          widget.painter is Vietnam3DMapPainter,
                    ),
                  )
                  .painter!
              as Vietnam3DMapPainter;
      expect(full.projection.spanLat, greaterThan(focused.projection.spanLat));

      // Bấm quay lại toàn quốc
      await tester.tap(
        find.byKey(const ValueKey('admin-overview-back-national')),
      );
      await tester.pumpAndSettle();
      expect(find.text('TỈNH ĐANG CHỌN: TP. HỒ CHÍ MINH'), findsNothing);
      expect(find.byKey(const ValueKey('vietnam-hotspot-79')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Admin provincial multi-chart cockpit adapts cleanly on 320x568 with 160 percent text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        adminTestApp(
          AdminDashboardScreen(
            repository: FakeAdminRepository(),
            twinRepository: _FakeAdminTwinRepository(),
            tileProvider: _TestTiles(),
            provinceCode: '79',
            onProvinceChanged: (_) {},
            onNavigate: (_) {},
            onProfileChanges: () {},
          ),
          scale: 1.6,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TỔNG VẬN ĐƠN TỈNH'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('BIỂU ĐỒ CƠ CẤU'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('BIỂU ĐỒ CƠ CẤU'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
