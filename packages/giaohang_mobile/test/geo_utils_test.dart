import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/utils/geo_utils.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('GeoUtils driver demo offset', () {
    test('áp tọa độ TP.HCM cố định cho đủ ba tài khoản demo', () {
      expect(GeoUtils.enableTestDriverOffsets, isTrue);

      final taixe1 = GeoUtils.applyTestDriverOffset(
        email: 'taixe@gmail.com',
        lat: 10.7769,
        lng: 106.7009,
      );
      final taixe2 = GeoUtils.applyTestDriverOffset(
        email: '  TAIXE2@gmail.com ',
        lat: 10.7769,
        lng: 106.7009,
      );
      final taixe3 = GeoUtils.applyTestDriverOffset(
        email: 'taixe3@gmail.com',
        lat: 10.7769,
        lng: 106.7009,
      );

      expect(GeoUtils.hasTestDriverOffset('taixe@gmail.com'), isTrue);
      expect(GeoUtils.hasTestDriverOffset('taixe2@gmail.com'), isTrue);
      expect(GeoUtils.hasTestDriverOffset('taixe3@gmail.com'), isTrue);
      expect(taixe1, const LatLng(10.8905489, 106.7029642));
      expect(taixe2, const LatLng(10.8915997, 106.703963));
      expect(taixe3, const LatLng(10.892724, 106.7048774));
    });

    test('giữ ba vị trí demo không chồng lên nhau', () {
      const baseLat = 10.7769;
      const baseLng = 106.7009;
      final taixe2 = GeoUtils.applyTestDriverOffset(
        email: 'taixe2@gmail.com',
        lat: baseLat,
        lng: baseLng,
      );
      final taixe3 = GeoUtils.applyTestDriverOffset(
        email: 'taixe3@gmail.com',
        lat: baseLat,
        lng: baseLng,
      );

      final taixe1 = GeoUtils.applyTestDriverOffset(
        email: 'taixe@gmail.com',
        lat: baseLat,
        lng: baseLng,
      );
      final taixe2ToTaixe3 = GeoUtils.distanceMeters(
        fromLat: taixe2.latitude,
        fromLng: taixe2.longitude,
        toLat: taixe3.latitude,
        toLng: taixe3.longitude,
      );
      final taixe1ToTaixe2 = GeoUtils.distanceMeters(
        fromLat: taixe1.latitude,
        fromLng: taixe1.longitude,
        toLat: taixe2.latitude,
        toLng: taixe2.longitude,
      );

      expect(taixe2ToTaixe3, greaterThan(100));
      expect(taixe1ToTaixe2, greaterThan(100));
    });
  });
}
