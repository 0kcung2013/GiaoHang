import 'package:latlong2/latlong.dart';

enum TrackingMapPhase {
  toPickup,
  toDelivery,
  completed,
  returnApproved,
  returning,
  returned;

  factory TrackingMapPhase.fromStatus(String status) {
    return switch (status) {
      'delivering' => TrackingMapPhase.toDelivery,
      'delivered' => TrackingMapPhase.completed,
      'return_approved' => TrackingMapPhase.returnApproved,
      'returning' => TrackingMapPhase.returning,
      'returned' => TrackingMapPhase.returned,
      _ => TrackingMapPhase.toPickup,
    };
  }

  bool get tracksLiveDriver =>
      this != TrackingMapPhase.completed && this != TrackingMapPhase.returned;

  bool get isReturn =>
      this == returnApproved || this == returning || this == returned;

  String get legend => switch (this) {
    TrackingMapPhase.toPickup => 'T → L · đang lấy hàng',
    TrackingMapPhase.toDelivery => 'T → G · đang giao',
    TrackingMapPhase.completed => 'L → G · đã giao hàng',
    TrackingMapPhase.returnApproved => 'T → H · đã duyệt hoàn hàng',
    TrackingMapPhase.returning => 'T → H · đang hoàn hàng',
    TrackingMapPhase.returned => 'Đã hoàn hàng',
  };

  LatLng? visibleDriverPosition({
    required LatLng? latestDriverPosition,
    required LatLng delivery,
    LatLng? returnDestination,
  }) {
    if (this == TrackingMapPhase.completed) {
      return delivery;
    }
    if (this == TrackingMapPhase.returned) return returnDestination;
    return latestDriverPosition;
  }

  List<LatLng> routeWaypoints({
    required LatLng? driver,
    required LatLng pickup,
    required LatLng delivery,
    LatLng? returnOrigin,
    LatLng? returnDestination,
  }) {
    if (isReturn) {
      if (returnDestination == null) return [?driver];
      final origin = tracksLiveDriver ? driver ?? returnOrigin : returnOrigin;
      return [?origin, returnDestination];
    }
    if (this == TrackingMapPhase.completed || driver == null) {
      return [pickup, delivery];
    }

    return [driver, this == TrackingMapPhase.toDelivery ? delivery : pickup];
  }

  List<LatLng> cameraPoints({
    required LatLng? driver,
    required LatLng pickup,
    required LatLng delivery,
  }) {
    return routeWaypoints(driver: driver, pickup: pickup, delivery: delivery);
  }
}
