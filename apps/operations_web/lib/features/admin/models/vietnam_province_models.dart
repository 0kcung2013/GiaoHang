import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;

import 'admin_twin_snapshot.dart';
import '../widgets/twin/map/vietnam_provinces_geo.dart';

/// Thống kê tổng hợp theo từng tỉnh/thành phố từ bản chụp Digital Twin.
class VietnamProvinceStats {
  const VietnamProvinceStats({
    required this.geo,
    this.points = const [],
    this.orderCount = 0,
    this.deliveredOrders = 0,
    this.inProgressOrders = 0,
    this.waitingOrders = 0,
    this.lateOrders = 0,
    this.cancelledOrders = 0,
    this.driverCount = 0,
    this.busyDrivers = 0,
    this.readyDrivers = 0,
    this.ticketCount = 0,
    this.overdueTickets = 0,
    this.hourly = const [],
    this.categories = const [],
    this.vehicles = const [],
    this.ticketPriorities = const [],
    this.subZones = const [],
  });

  final VietnamProvinceGeo geo;
  final List<AdminTwinPoint> points;
  final int orderCount;
  final int deliveredOrders;
  final int inProgressOrders;
  final int waitingOrders;
  final int lateOrders;
  final int cancelledOrders;
  final int driverCount;
  final int busyDrivers;
  final int readyDrivers;
  final int ticketCount;
  final int overdueTickets;
  final List<AdminTwinHour> hourly;
  final List<AdminTwinKeyCount> categories;
  final List<AdminTwinKeyCount> vehicles;
  final List<AdminTwinKeyCount> ticketPriorities;
  final List<AdminTwinKeyCount> subZones;

  int get totalActivity => orderCount + driverCount + ticketCount;
  bool get hasAlert => lateOrders > 0 || overdueTickets > 0;

  double? get onTimeRatePct {
    if (orderCount <= 0) return null;
    final onTime = math.max(0, orderCount - lateOrders);
    return (onTime * 100.0) / orderCount;
  }

  double? get successRatePct {
    final terminal = deliveredOrders + cancelledOrders;
    if (terminal <= 0) return null;
    return (deliveredOrders * 100.0) / terminal;
  }

  double? get fleetReadyRatePct {
    if (driverCount <= 0) return null;
    return (readyDrivers * 100.0) / driverCount;
  }

  double? get ticketSlaRatePct {
    if (ticketCount <= 0) return null;
    final ok = math.max(0, ticketCount - overdueTickets);
    return (ok * 100.0) / ticketCount;
  }

  List<AdminTwinKeyCount> get statusDistribution => [
    if (deliveredOrders > 0)
      AdminTwinKeyCount(key: 'delivered', count: deliveredOrders),
    if (inProgressOrders > 0)
      AdminTwinKeyCount(key: 'in_progress', count: inProgressOrders),
    if (waitingOrders > 0)
      AdminTwinKeyCount(key: 'waiting_pickup', count: waitingOrders),
    if (cancelledOrders > 0)
      AdminTwinKeyCount(key: 'cancelled_returned', count: cancelledOrders),
  ];

  List<AdminTwinAlert> scopedAlerts(List<AdminTwinAlert> all) {
    final codes = {
      for (final p in points)
        if (p.code != null && p.code!.isNotEmpty) p.code!,
    };
    return [
      for (final a in all)
        if (!a.isAuto &&
            ((a.lat != null &&
                    a.lng != null &&
                    VietnamProvinceSpatialIndex.findProvinceAt(
                          a.lng!,
                          a.lat!,
                        )?.code ==
                        geo.code) ||
                (a.code != null && codes.contains(a.code))))
          a,
    ];
  }

  List<AdminTwinFeedItem> scopedFeed(List<AdminTwinFeedItem> all) {
    final codes = {
      for (final p in points)
        if (p.code != null && p.code!.isNotEmpty) p.code!,
    };
    return [
      for (final f in all)
        if ((f.lat != null &&
                f.lng != null &&
                VietnamProvinceSpatialIndex.findProvinceAt(
                      f.lng!,
                      f.lat!,
                    )?.code ==
                    geo.code) ||
            (f.code != null && codes.contains(f.code)))
          f,
    ];
  }

  List<AdminTwinPoint> pointsOf(AdminTwinPointKind? kind) => kind == null
      ? points
      : points.where((p) => p.kind == kind).toList(growable: false);
}

/// Bộ định vị không gian & tổng hợp dữ liệu Digital Twin theo 34 tỉnh/thành Việt Nam.
class VietnamProvinceSpatialIndex {
  const VietnamProvinceSpatialIndex._();

  static final Map<String, VietnamProvinceGeo> byCode = {
    for (final p in vietnamProvincesGeo) p.code: p,
  };

  /// Kiểm tra điểm `(lng, lat)` nằm trong một vòng đa giác phẳng `[lng0, lat0, ...]`.
  static bool pointInRing(double lng, double lat, List<double> ring) {
    final n = ring.length ~/ 2;
    if (n < 3) return false;
    var inside = false;
    var j = n - 1;
    for (var i = 0; i < n; i++) {
      final ax = ring[i * 2];
      final ay = ring[i * 2 + 1];
      final bx = ring[j * 2];
      final by = ring[j * 2 + 1];
      final intersects =
          ((ay > lat) != (by > lat)) &&
          (lng < ((bx - ax) * (lat - ay)) / (by - ay) + ax);
      if (intersects) inside = !inside;
      j = i;
    }
    return inside;
  }

  /// Kiểm tra tọa độ thuộc địa giới một tỉnh cụ thể.
  static bool contains(VietnamProvinceGeo province, double lng, double lat) {
    if (lng < province.minLng ||
        lng > province.maxLng ||
        lat < province.minLat ||
        lat > province.maxLat) {
      return false;
    }
    for (final ring in province.rings) {
      if (pointInRing(lng, lat, ring)) return true;
    }
    return false;
  }

  /// Tìm tỉnh chứa tọa độ `(lng, lat)`. Nếu nằm sát bờ biển (trong bán kính ~0.22°),
  /// fallback về tỉnh gần nhất để không bỏ sót đơn ven biển.
  static VietnamProvinceGeo? findProvinceAt(
    double lng,
    double lat, {
    bool coastalFallback = true,
  }) {
    if (!lng.isFinite || !lat.isFinite) return null;
    for (final province in vietnamProvincesGeo) {
      if (contains(province, lng, lat)) return province;
    }
    if (!coastalFallback) return null;
    if (lng < vietnamMinLng - 0.5 ||
        lng > vietnamMaxLng + 0.8 ||
        lat < vietnamMinLat - 0.5 ||
        lat > vietnamMaxLat + 0.5) {
      return null;
    }
    VietnamProvinceGeo? nearest;
    var bestDistSq = 0.22 * 0.22;
    for (final province in vietnamProvincesGeo) {
      final clampedLng = lng.clamp(province.minLng, province.maxLng);
      final clampedLat = lat.clamp(province.minLat, province.maxLat);
      final dx = lng - clampedLng;
      final dy = lat - clampedLat;
      final dSq = dx * dx + dy * dy;
      if (dSq < bestDistSq) {
        bestDistSq = dSq;
        nearest = province;
      }
    }
    return nearest;
  }

  /// Nhóm toàn bộ tọa độ thực từ [AdminTwinSnapshot] vào 34 tỉnh/thành phố.
  static Map<String, VietnamProvinceStats> aggregate(
    AdminTwinSnapshot snapshot, {
    Map<String, VietnamProvinceStats> previous = const {},
  }) {
    final buckets = <String, List<AdminTwinPoint>>{
      for (final p in vietnamProvincesGeo) p.code: <AdminTwinPoint>[],
    };

    for (final point in snapshot.points) {
      final province = findProvinceAt(point.lng, point.lat);
      if (province != null) {
        buckets[province.code]!.add(point);
      }
    }

    final result = <String, VietnamProvinceStats>{};
    for (final geo in vietnamProvincesGeo) {
      final bucket = buckets[geo.code]!;
      final existing = previous[geo.code];
      if (existing != null && listEquals(existing.points, bucket)) {
        result[geo.code] = existing;
        continue;
      }
      final pts = List<AdminTwinPoint>.unmodifiable(bucket);
      var orders = 0, delivered = 0, inProgress = 0, waiting = 0, late = 0;
      var cancelled = 0, drivers = 0, busy = 0, ready = 0, tickets = 0;
      var overdueTickets = 0;
      final hourlyOrders = List<int>.filled(24, 0);
      final hourlyTickets = List<int>.filled(24, 0);
      final categoryMap = <String, int>{};
      final vehicleMap = <String, int>{};
      final priorityMap = <String, int>{};
      final subZoneMap = <String, int>{};
      final coreRadius =
          math.min(geo.maxLng - geo.minLng, geo.maxLat - geo.minLat) * 0.18;

      for (final p in pts) {
        final vnHour = p.createdAt?.toUtc().add(const Duration(hours: 7)).hour;
        final dLng = p.lng - geo.centerLng;
        final dLat = p.lat - geo.centerLat;
        final zoneKey = (dLng * dLng + dLat * dLat) <= coreRadius * coreRadius
            ? 'Vùng lõi trung tâm'
            : (dLat >= 0
                  ? (dLng >= 0 ? 'Cụm Đông Bắc' : 'Cụm Tây Bắc')
                  : (dLng >= 0 ? 'Cụm Đông Nam' : 'Cụm Tây Nam'));
        subZoneMap[zoneKey] = (subZoneMap[zoneKey] ?? 0) + 1;

        switch (p.kind) {
          case AdminTwinPointKind.order:
            orders++;
            if (p.flag) late++;
            switch (p.status) {
              case 'delivered':
                delivered++;
              case 'pending' || 'confirmed':
                waiting++;
              case 'cancelled' || 'returned':
                cancelled++;
              default:
                inProgress++;
            }
            if (vnHour != null) hourlyOrders[vnHour]++;
            final cat = p.itemCategory ?? 'unclassified';
            categoryMap[cat] = (categoryMap[cat] ?? 0) + 1;
          case AdminTwinPointKind.driver:
            drivers++;
            if (p.flag) busy++;
            if (p.ready) ready++;
            final veh = p.vehicleType ?? 'Xe máy';
            vehicleMap[veh] = (vehicleMap[veh] ?? 0) + 1;
          case AdminTwinPointKind.ticket:
            tickets++;
            if (p.flag) overdueTickets++;
            if (vnHour != null) hourlyTickets[vnHour]++;
            final pri = p.priority ?? (p.flag ? 'high' : 'normal');
            priorityMap[pri] = (priorityMap[pri] ?? 0) + 1;
        }
      }

      List<AdminTwinKeyCount> sortedCounts(Map<String, int> m) =>
          m.entries
              .map((e) => AdminTwinKeyCount(key: e.key, count: e.value))
              .toList()
            ..sort((a, b) => b.count.compareTo(a.count));

      final categories = sortedCounts(categoryMap);
      final vehicles = sortedCounts(vehicleMap);
      final priorities = sortedCounts(priorityMap);
      final subZones = sortedCounts(subZoneMap);

      result[geo.code] = VietnamProvinceStats(
        geo: geo,
        points: pts,
        orderCount: orders,
        deliveredOrders: delivered,
        inProgressOrders: inProgress,
        waitingOrders: waiting,
        lateOrders: late,
        cancelledOrders: cancelled,
        driverCount: drivers,
        busyDrivers: busy,
        readyDrivers: ready,
        ticketCount: tickets,
        overdueTickets: overdueTickets,
        hourly: [
          for (var h = 0; h < 24; h++)
            AdminTwinHour(
              hour: h,
              orders: hourlyOrders[h],
              tickets: hourlyTickets[h],
            ),
        ],
        categories: List.unmodifiable(categories),
        vehicles: List.unmodifiable(vehicles),
        ticketPriorities: List.unmodifiable(priorities),
        subZones: List.unmodifiable(subZones),
      );
    }
    return Map.unmodifiable(result);
  }

  /// Danh sách tỉnh đang có hoạt động, sắp xếp giảm dần theo tổng số điểm.
  static List<VietnamProvinceStats> activeSorted(
    Map<String, VietnamProvinceStats> map,
  ) {
    final active = map.values.where((s) => s.totalActivity > 0).toList()
      ..sort((a, b) {
        final cmp = b.totalActivity.compareTo(a.totalActivity);
        return cmp != 0 ? cmp : a.geo.name.compareTo(b.geo.name);
      });
    return active;
  }
}
