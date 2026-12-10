import 'package:latlong2/latlong.dart';
import '../../../../../core/models/traffic_demo_clock.dart';

class TrafficDemoScenario {
  const TrafficDemoScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.pickupAddress,
    required this.pickup,
    required this.deliveryAddress,
    required this.delivery,
    required this.isCongested,
    this.swipes = const [],
  });

  final String id;
  final String title;
  final String subtitle;
  final String pickupAddress;
  final LatLng pickup;
  final String deliveryAddress;
  final LatLng delivery;
  final bool isCongested;

  // Synthetic pairs of arrival and collection times, minutes since midnight.
  final List<(int, int)> swipes;
  int get pickupMinutes {
    final waits = swipes.map((pair) => pair.$2 - pair.$1).toList()..sort();
    return waits[waits.length ~/ 2];
  }

  static const warehouse1 = TrafficDemoScenario(
    id: 'warehouse_1',
    title: 'Kho hàng 1',
    subtitle: 'Lịch sử mẫu',
    pickupAddress: 'Kho hàng 1 · TP.HCM',
    pickup: _samplePickup,
    deliveryAddress: _sampleDeliveryAddress,
    delivery: _sampleDelivery,
    isCongested: false,
    swipes: [(540, 542), (600, 603), (660, 665), (720, 723), (780, 784)],
  );
  static const warehouse2 = TrafficDemoScenario(
    id: 'warehouse_2',
    title: 'Kho hàng 2',
    subtitle: 'Lịch sử mẫu',
    pickupAddress: 'Kho hàng 2 · TP.HCM',
    pickup: LatLng(10.89104, 106.70141),
    deliveryAddress: _sampleDeliveryAddress,
    delivery: _sampleDelivery,
    isCongested: false,
    swipes: [(540, 548), (600, 613), (660, 670), (720, 729), (780, 791)],
  );

  /// Comparison hours; operational assignment clocks remain real.
  String get key =>
      isCongested ? TrafficDemoClock.peak : TrafficDemoClock.offPeak;
  DateTime get forecastAt => TrafficDemoClock.forecastAt(key)!;

  // Coordinates from GH-10643, with labels for new demo orders.
  static const _samplePickup = LatLng(10.8909426410856, 106.701318121305);
  static const _sampleDelivery = LatLng(10.8867033446086, 106.696797467404);
  static const _samplePickupAddress = 'Điểm lấy mẫu · TP.HCM';
  static const _sampleDeliveryAddress = 'Điểm giao mẫu · TP.HCM';

  static const hcmHistoricCongestion = TrafficDemoScenario(
    id: 'hcm_tran_quoc_thao_historic_congestion',
    title: 'Cao điểm · 18:00',
    subtitle: 'Demo cùng quãng đường',
    pickupAddress: _samplePickupAddress,
    pickup: _samplePickup,
    deliveryAddress: _sampleDeliveryAddress,
    delivery: _sampleDelivery,
    isCongested: true,
  );

  static const hcmHistoricClearTraffic = TrafficDemoScenario(
    id: 'hcm_central_historic_clear_traffic',
    title: 'Ngoài cao điểm · 12:00',
    subtitle: 'Demo cùng quãng đường',
    pickupAddress: _samplePickupAddress,
    pickup: _samplePickup,
    deliveryAddress: _sampleDeliveryAddress,
    delivery: _sampleDelivery,
    isCongested: false,
  );
}
