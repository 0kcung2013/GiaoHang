import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/admin/widgets/twin/map/admin_weather_layer.dart';
import 'package:operations_web/features/admin/widgets/twin/map/admin_weather_program_dialog.dart';
import 'package:operations_web/features/support_reviews/twin/review_hud_theme.dart';

void main() {
  testWidgets('a selected province shows current support and its budget', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: reviewHudThemeData(ThemeData.dark()),
        home: Scaffold(
          body: AdminWeatherLayer(
            provinceCode: '48',
            project: (_, _) => const Offset(120, 250),
            load: () async => [
              AdminWeatherProvince.fromJson({
                'province_code': '48',
                'province_name': 'Đà Nẵng',
                'lat': 16.1,
                'lng': 108.2,
                'sample': {
                  'condition': 'rain',
                  'temperature': 28,
                  'observed_at': '2026-12-09T08:00:00Z',
                },
                'program': {
                  'enabled': true,
                  'rain': 5000,
                  'heat': 3000,
                  'cap': 100000,
                },
                'amount': 5000,
                'paid': 10000,
                'committed': 15000,
                'source_enabled': true,
              }),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Mưa vừa hoặc lớn · +5.000đ/đơn đủ điều kiện'),
      findsOneWidget,
    );
    expect(
      find.text('Đã chi 10.000đ · Giữ chỗ 5.000đ · Trần 100.000đ'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cấu hình hỗ trợ'));
    await tester.pumpAndSettle();
    expect(find.text('Hỗ trợ thời tiết · Đà Nẵng'), findsOneWidget);
    expect(find.text('Trần ngân sách mỗi ngày'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
