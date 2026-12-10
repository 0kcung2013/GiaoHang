/// Mô hình đọc bản chụp Digital Twin cho Admin.
///
/// Gộp ba nguồn chỉ-đọc hiện có: `support_dashboard_snapshot` (vận hành),
/// `case_management_dashboard` (hồ sơ CSKH/sự cố) và `admin_dashboard_stats`
/// (doanh thu). Mọi trường có thể thiếu đều là `null` để UI hiển thị "—",
/// không bao giờ coi dữ liệu chưa biết là 0.
enum AdminTwinPointKind { order, driver, ticket }

class AdminTwinKeyCount {
  const AdminTwinKeyCount({required this.key, required this.count});
  final String key;
  final int count;
}

class AdminTwinHour {
  const AdminTwinHour({
    required this.hour,
    required this.orders,
    required this.tickets,
  });
  final int hour, orders, tickets;
}

class AdminTwinPoint {
  const AdminTwinPoint({
    required this.kind,
    required this.lat,
    required this.lng,
    this.flag = false,
    this.status,
    this.code,
    this.createdAt,
    this.itemCategory,
    this.driverCode,
    this.vehicleType,
    this.ready = false,
    this.subject,
    this.priority,
  });
  final AdminTwinPointKind kind;
  final double lat, lng;

  /// Đơn: trễ hạn. Tài xế: đang bận. Hồ sơ: quá hạn SLA.
  final bool flag;
  final String? status, code;
  final DateTime? createdAt;
  final String? itemCategory, driverCode, vehicleType, subject, priority;
  final bool ready;

  Object get _values => (
    kind,
    lat,
    lng,
    flag,
    status,
    code,
    createdAt,
    itemCategory,
    driverCode,
    vehicleType,
    subject,
    priority,
    ready,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminTwinPoint && _values == other._values;

  @override
  int get hashCode => _values.hashCode;
}

class AdminTwinFeedItem {
  const AdminTwinFeedItem({
    required this.kind,
    required this.id,
    required this.title,
    this.orderId,
    this.code,
    this.status,
    this.level,
    this.at,
    this.lat,
    this.lng,
    this.slaOverdue = false,
  });
  final String kind, id, title;
  final String? orderId, code, status, level;
  final DateTime? at;
  final double? lat, lng;
  final bool slaOverdue;
}

class AdminTwinAlert {
  const AdminTwinAlert({
    required this.type,
    required this.severity,
    required this.message,
    this.entityId,
    this.orderId,
    this.code,
    this.driverCode,
    this.at,
    this.lat,
    this.lng,
    this.isAuto = false,
  });
  final String type, severity, message;
  final String? entityId, orderId, code, driverCode;
  final DateTime? at;
  final double? lat, lng;
  final bool isAuto;

  int get rank => switch (severity) {
    'critical' => 0,
    'high' => 1,
    'warning' => 2,
    _ => 3,
  };
}

class AdminTwinCaseStats {
  const AdminTwinCaseStats({
    this.active,
    this.unassigned,
    this.slaOverdue,
    this.waitingAdmin,
    this.criticalActive,
    this.systemActive,
    this.avgFirstResponseMinutes,
  });
  final int? active, unassigned, slaOverdue, waitingAdmin;
  final int? criticalActive, systemActive;
  final double? avgFirstResponseMinutes;
}

class AdminTwinSnapshot {
  const AdminTwinSnapshot({
    required this.generatedAt,
    required this.range,
    this.totalOrders,
    this.deliveredCount,
    this.cancelledCount,
    this.returnedCount,
    this.successRatePct,
    this.deliveredLateCount,
    this.activeOverdueOrders,
    this.liveOpenHumanTickets,
    this.liveOverdueHumanTickets,
    this.avgHumanFrtMin,
    this.approvedDrivers,
    this.onlineDrivers,
    this.readyDrivers,
    this.businessCustomers,
    this.supportStaff,
    this.waitingPickup,
    this.inProgress,
    this.lateOrders,
    this.cancelledReturned,
    this.hourly = const [],
    this.payments = const [],
    this.vehicles = const [],
    this.riskCategories = const [],
    this.topCargo = const [],
    this.avgRating,
    this.totalReviews,
    this.lowRatingReviews,
    this.pendingReviewCases,
    this.points = const [],
    this.feed = const [],
    this.alerts = const [],
    this.supportCases,
    this.riskCases,
    this.revenue,
  });

  final DateTime generatedAt;
  final String range;
  final int? totalOrders, deliveredCount, cancelledCount, returnedCount;
  final double? successRatePct;
  final int? deliveredLateCount, activeOverdueOrders;
  final int? liveOpenHumanTickets, liveOverdueHumanTickets;
  final double? avgHumanFrtMin;
  final int? approvedDrivers, onlineDrivers, readyDrivers;
  final int? businessCustomers, supportStaff;
  final int? waitingPickup, inProgress, lateOrders, cancelledReturned;
  final List<AdminTwinHour> hourly;
  final List<AdminTwinKeyCount> payments, vehicles, riskCategories, topCargo;
  final double? avgRating;
  final int? totalReviews, lowRatingReviews, pendingReviewCases;
  final List<AdminTwinPoint> points;
  final List<AdminTwinFeedItem> feed;
  final List<AdminTwinAlert> alerts;
  final AdminTwinCaseStats? supportCases, riskCases;
  final int? revenue;

  int get criticalAlerts =>
      alerts.where((a) => a.rank <= 1 && !a.isAuto).length;

  List<AdminTwinAlert> get actionableAlerts =>
      alerts.where((a) => !a.isAuto).toList(growable: false);

  List<AdminTwinAlert> get autoAlerts =>
      alerts.where((a) => a.isAuto).toList(growable: false);

  List<AdminTwinPoint> pointsOf(AdminTwinPointKind kind) =>
      points.where((p) => p.kind == kind).toList(growable: false);

  /// [snapshot] là kết quả `support_dashboard_snapshot`; [cases] và [stats] là
  /// nguồn bổ sung, có thể `null` khi nguồn đó lỗi.
  factory AdminTwinSnapshot.fromJson(
    Map<String, dynamic> snapshot, {
    Map<String, dynamic>? cases,
    Map<String, dynamic>? stats,
  }) {
    final meta = _map(snapshot['meta']);
    final kpis = _map(snapshot['kpis']);
    final overview = _map(snapshot['overview']);
    final status = _map(snapshot['status_counts']);
    final donuts = _map(snapshot['donuts']);
    final reviews = _map(snapshot['reviews_summary']);
    final mapData = _map(snapshot['map_data']);
    final generatedAt = _date(meta['generated_at']) ?? DateTime.now();
    return AdminTwinSnapshot(
      generatedAt: generatedAt,
      range: _str(meta['range']) ?? 'all',
      totalOrders: _int(kpis['total_orders']),
      deliveredCount: _int(kpis['delivered_count']),
      cancelledCount: _int(kpis['cancelled_count']),
      returnedCount: _int(kpis['returned_count']),
      successRatePct: _dbl(kpis['success_rate_pct']),
      deliveredLateCount: _int(kpis['delivered_late_count']),
      activeOverdueOrders: _int(kpis['active_overdue_orders']),
      liveOpenHumanTickets: _int(kpis['live_open_human_tickets']),
      liveOverdueHumanTickets: _int(kpis['live_overdue_human_tickets']),
      avgHumanFrtMin: _dbl(kpis['avg_human_frt_min']),
      approvedDrivers: _int(overview['approved_drivers']),
      onlineDrivers: _int(overview['online_drivers']),
      readyDrivers: _int(overview['ready_drivers_3m']),
      businessCustomers: _int(overview['business_customers']),
      supportStaff: _int(overview['support_staff']),
      waitingPickup: _int(status['waiting_pickup']),
      inProgress: _int(status['in_progress']),
      lateOrders: _int(status['late']),
      cancelledReturned: _int(status['cancelled_returned']),
      hourly: [
        for (final row in _list(snapshot['hourly']))
          AdminTwinHour(
            hour: _int(row['hour']) ?? 0,
            orders: _int(row['orders']) ?? 0,
            tickets: _int(row['human_tickets']) ?? 0,
          ),
      ],
      payments: _keyCounts(donuts['payments']),
      vehicles: _keyCounts(donuts['vehicles']),
      riskCategories: _keyCounts(donuts['risk_categories']),
      topCargo: _keyCounts(snapshot['top_cargo']),
      avgRating: _dbl(reviews['avg_rating']),
      totalReviews: _int(reviews['total_reviews']),
      lowRatingReviews: _int(reviews['low_rating_1_3']),
      pendingReviewCases: _int(reviews['pending_review_cases']),
      points: _points(mapData),
      feed: [
        for (final row in _list(snapshot['realtime_feed']))
          AdminTwinFeedItem(
            kind: _str(row['kind']) ?? 'order',
            id: _str(row['id']) ?? '',
            title: _str(row['title']) ?? '',
            orderId: _str(row['order_id']),
            code: _str(row['code']),
            status: _str(row['status']),
            level: _str(row['level']),
            at: _date(row['at']),
            lat: _dbl(row['lat']),
            lng: _dbl(row['lng']),
            slaOverdue: row['sla_overdue'] == true,
          ),
      ],
      alerts: [
        for (final row in _list(snapshot['alerts']))
          _parseAlert(row, generatedAt),
      ],
      supportCases: cases == null ? null : _caseStats(_map(cases['support'])),
      riskCases: cases == null ? null : _caseStats(_map(cases['risk'])),
      revenue: stats == null ? null : _int(stats['total_revenue']),
    );
  }

  static AdminTwinAlert _parseAlert(
    Map<String, dynamic> row,
    DateTime generatedAt,
  ) {
    final type = _str(row['type']) ?? '';
    var severity = _str(row['severity']) ?? 'info';
    var message = _str(row['message']) ?? '';
    final at = _date(row['at']);
    final isAuto = row['is_auto'] == true;

    // Tránh hiển thị đếm ngược hàng chục triệu phút với đơn demo có hạn năm 2099.
    if (type == 'order_expiring' &&
        at != null &&
        at.difference(generatedAt).inHours >= 24) {
      message = 'Đơn đang chờ tài xế nhận (chưa giới hạn thời gian)';
      severity = 'info';
    }

    return AdminTwinAlert(
      type: type,
      severity: severity,
      message: message,
      entityId: _str(row['entity_id']),
      orderId: _str(row['order_id']),
      code: _str(row['code']),
      driverCode: _str(row['driver_code']),
      at: at,
      lat: _dbl(row['lat']),
      lng: _dbl(row['lng']),
      isAuto: isAuto,
    );
  }

  static AdminTwinCaseStats _caseStats(Map<String, dynamic> row) =>
      AdminTwinCaseStats(
        active: _int(row['active']),
        unassigned: _int(row['unassigned']),
        slaOverdue: _int(row['sla_overdue']),
        waitingAdmin: _int(row['waiting_admin']),
        criticalActive: _int(row['critical_active']),
        systemActive: _int(row['system_active']),
        avgFirstResponseMinutes: _dbl(row['avg_first_response_minutes']),
      );

  static List<AdminTwinPoint> _points(Map<String, dynamic> mapData) {
    final points = <AdminTwinPoint>[];
    void add(
      Object? source,
      AdminTwinPointKind kind,
      bool Function(Map<String, dynamic>) flag,
    ) {
      for (final row in _list(source)) {
        final lat = _dbl(row['lat']), lng = _dbl(row['lng']);
        // Điểm (0,0) và điểm thiếu tọa độ không thuộc bản đồ phân bố.
        if (lat == null || lng == null || (lat == 0 && lng == 0)) continue;
        points.add(
          AdminTwinPoint(
            kind: kind,
            lat: lat,
            lng: lng,
            flag: flag(row),
            status: _str(row['status']),
            code: _str(row['code']),
            createdAt: _date(row['created_at'] ?? row['gps_at']),
            itemCategory: _str(row['item_category']),
            driverCode: _str(row['driver_code']),
            vehicleType: _str(row['vehicle_type']),
            ready: row['ready'] == true,
            subject: _str(row['subject']),
            priority: _str(row['priority']),
          ),
        );
      }
    }

    add(mapData['orders'], AdminTwinPointKind.order, (r) => r['late'] == true);
    add(
      mapData['drivers'],
      AdminTwinPointKind.driver,
      (r) => r['busy'] == true,
    );
    add(
      mapData['tickets'],
      AdminTwinPointKind.ticket,
      (r) => r['overdue'] == true,
    );
    return points;
  }

  static List<AdminTwinKeyCount> _keyCounts(Object? source) => [
    for (final row in _list(source))
      if (_str(row['key']) != null)
        AdminTwinKeyCount(
          key: _str(row['key'])!,
          count: _int(row['count']) ?? 0,
        ),
  ];

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static List<Map<String, dynamic>> _list(Object? value) => value is List
      ? [
          for (final item in value)
            if (item is Map) Map<String, dynamic>.from(item),
        ]
      : const [];

  static int? _int(Object? value) => value is num ? value.toInt() : null;
  static double? _dbl(Object? value) => value is num ? value.toDouble() : null;
  static String? _str(Object? value) {
    final text = value?.toString();
    return text == null || text.isEmpty ? null : text;
  }

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.tryParse(value.toString());
}
