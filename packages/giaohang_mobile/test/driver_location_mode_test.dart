import 'package:giaohang_mobile/core/location/driver_location_producer_policy.dart';
import 'package:giaohang_mobile/core/providers/location_providers.dart';
import 'package:giaohang_mobile/core/utils/geo_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('DriverLocationMode', () {
    test('keeps configured demo accounts enabled in installed builds', () {
      expect(GeoUtils.enableTestDriverOffsets, isTrue);
    });

    test('defaults the demo app session to current-position demo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(driverLocationModeProvider),
        DriverLocationMode.demoCurrentPosition,
      );
    });

    test('demo mode maps raw GPS to the fixed point for the driver email', () {
      final resolved = DriverLocationMode.demoHcm.resolveRawGps(
        email: 'taixe@gmail.com',
        lat: 21.0285,
        lng: 105.8542,
      );

      expect(resolved, const LatLng(10.8905489, 106.7029642));
      expect(
        DriverLocationMode.demoHcm.rawGpsCoordinateSpace,
        LocationIngestCoordinateSpace.rawGps,
      );
    });

    test('device mode keeps raw GPS and bypasses the demo mapping', () {
      final resolved = DriverLocationMode.deviceGps.resolveRawGps(
        email: 'taixe@gmail.com',
        lat: 21.0285,
        lng: 105.8542,
      );

      expect(resolved, const LatLng(21.0285, 105.8542));
      expect(
        DriverLocationMode.deviceGps.rawGpsCoordinateSpace,
        LocationIngestCoordinateSpace.mapCoordinates,
      );
    });

    test('current-position demo starts at raw GPS without a fixed offset', () {
      final resolved = DriverLocationMode.demoCurrentPosition.resolveRawGps(
        email: 'taixe@gmail.com',
        lat: 21.0285,
        lng: 105.8542,
      );
      expect(resolved, const LatLng(21.0285, 105.8542));
      expect(
        DriverLocationMode.demoCurrentPosition.rawGpsCoordinateSpace,
        LocationIngestCoordinateSpace.currentDemoGps,
      );
    });
  });
}
