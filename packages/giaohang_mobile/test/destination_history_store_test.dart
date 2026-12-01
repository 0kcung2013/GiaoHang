import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/destination_history_store.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('history keeps recent points separately for each driver', () async {
    final store = DestinationHistoryStore();
    for (var i = 0; i < 12; i++) {
      await store.record(
        'driver-one',
        DispatchDestination(LatLng(10 + i / 100, 106), 'Điểm $i'),
      );
    }
    await store.record(
      'driver-two',
      const DispatchDestination(LatLng(11, 107), 'Điểm của tài xế khác'),
    );

    final reloaded = DestinationHistoryStore();
    final first = await reloaded.load('driver-one');
    expect(first.length, 10);
    expect(first.first.label, 'Điểm 11');
    expect(first.last.label, 'Điểm 2');
    final second = await reloaded.load('driver-two');
    expect(second.single.label, 'Điểm của tài xế khác');
  });

  test(
    'saving an existing point updates the label and moves it to the top',
    () async {
      final store = DestinationHistoryStore();
      await store.record(
        'driver',
        const DispatchDestination(LatLng(10.8, 106.7), 'Nhãn trước'),
      );
      await store.record(
        'driver',
        const DispatchDestination(LatLng(11, 107), 'Điểm khác'),
      );
      await store.record(
        'driver',
        const DispatchDestination(LatLng(10.8000000001, 106.7), 'Nhãn mới'),
      );

      final history = await store.load('driver');
      expect(history.map((point) => point.label), ['Nhãn mới', 'Điểm khác']);
      expect(history.first.point, const LatLng(10.8000000001, 106.7));
    },
  );
}
