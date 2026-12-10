import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import 'admin_weather_program_dialog.dart';

class AdminWeatherLayer extends StatefulWidget {
  const AdminWeatherLayer({
    required this.project,
    required this.provinceCode,
    this.load,
    super.key,
  });

  final Offset Function(double lng, double lat) project;
  final String? provinceCode;
  final Future<List<AdminWeatherProvince>> Function()? load;

  @override
  State<AdminWeatherLayer> createState() => _AdminWeatherLayerState();
}

class _AdminWeatherLayerState extends State<AdminWeatherLayer> {
  late Future<List<AdminWeatherProvince>> _weather;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _weather = _load();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => _refresh());
  }

  Future<List<AdminWeatherProvince>> _load() async {
    if (widget.load case final load?) return load();
    final list = await Supabase.instance.client.rpc<List<dynamic>>(
      'weather_admin_overview',
    );
    return list
        .map(
          (item) => AdminWeatherProvince.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  void _refresh() => setState(() {
    _weather = _load();
  });

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _edit(AdminWeatherProvince value) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => AdminWeatherProgramDialog(province: value),
    );
    if (mounted && changed == true) _refresh();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _weather,
    builder: (context, snapshot) {
      final provinces = snapshot.data ?? const <AdminWeatherProvince>[];
      final selected = provinces
          .where((value) => value.code == widget.provinceCode)
          .firstOrNull;
      final visible = selected == null ? provinces : [selected];
      return Stack(
        fit: StackFit.expand,
        children: [
          if (!snapshot.hasError)
            IgnorePointer(
              child: TweenAnimationBuilder(
                key: ValueKey(widget.provinceCode),
                tween: Tween<double>(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 700),
                builder: (context, phase, _) => CustomPaint(
                  painter: _WeatherPainter(
                    provinces: visible,
                    project: widget.project,
                    phase: phase,
                    focused: selected != null,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 10,
            left: 10,
            right: 48,
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: ReviewHudPanel(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (snapshot.hasError)
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Tải lại lớp thời tiết'),
                        )
                      else if (snapshot.connectionState ==
                              ConnectionState.waiting &&
                          provinces.isEmpty)
                        const Text('Đang tải thời tiết…')
                      else if (selected == null)
                        Text(
                          provinces.any((item) => item.sourceEnabled)
                              ? 'Mưa • Nắng gắt · Chọn tỉnh để xem hỗ trợ'
                              : 'Nguồn thời tiết chưa bật · Chọn tỉnh để cấu hình',
                          style: AppTextStyles.bodySmall,
                        )
                      else ...[
                        Text(selected.name, style: AppTextStyles.labelLarge),
                        Text(selected.subtitle, style: AppTextStyles.bodySmall),
                        if (selected.weather.observedAt case final observed?)
                          Text(
                            'Dữ liệu lúc ${TimeOfDay.fromDateTime(VietnamTime.toWallClock(observed)).format(context)}',
                            style: AppTextStyles.bodySmall,
                          ),
                        Text(
                          'Đã chi ${formatVnd(selected.paid)} · '
                          'Giữ chỗ ${formatVnd(selected.committed - selected.paid)} · '
                          'Trần ${formatVnd(selected.cap)}',
                          style: AppTextStyles.bodySmall,
                        ),
                        TextButton.icon(
                          onPressed: () => _edit(selected),
                          icon: const Icon(Icons.tune_rounded, size: 16),
                          label: const Text('Cấu hình hỗ trợ'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _WeatherPainter extends CustomPainter {
  const _WeatherPainter({
    required this.provinces,
    required this.project,
    required this.phase,
    required this.focused,
  });

  final List<AdminWeatherProvince> provinces;
  final Offset Function(double lng, double lat) project;
  final double phase;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = focused ? 30.0 : 9.0;
    final bounds = (Offset.zero & size).inflate(radius);
    for (final province in provinces) {
      final condition = province.weather.condition;
      if (!province.sourceEnabled ||
          (condition != WeatherCondition.rain &&
              condition != WeatherCondition.heat)) {
        continue;
      }
      final center = project(province.lng, province.lat);
      if (!bounds.contains(center)) continue;
      final color = condition == WeatherCondition.rain
          ? ReviewHudColors.cyan
          : ReviewHudColors.amber;
      final zone = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.35 * phase),
              color.withValues(alpha: 0.04),
            ],
          ).createShader(zone),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke,
      );
      if (condition == WeatherCondition.rain && focused) {
        canvas.save();
        canvas.clipPath(Path()..addOval(zone));
        final paint = Paint()
          ..color = color.withValues(alpha: 0.6)
          ..strokeCap = StrokeCap.round;
        for (var x = -3; x <= 3; x++) {
          for (var y = -3; y <= 3; y++) {
            final start = center + Offset(x * 10.0, y * 10.0 + phase * 10);
            canvas.drawLine(start, start + const Offset(-4, 7), paint);
          }
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherPainter oldDelegate) =>
      oldDelegate.provinces != provinces ||
      oldDelegate.project != project ||
      oldDelegate.phase != phase ||
      oldDelegate.focused != focused;
}
