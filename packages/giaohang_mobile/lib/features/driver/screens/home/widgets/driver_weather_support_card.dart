import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/driver_ui_tokens.dart';

final driverWeatherSupportProvider = FutureProvider.autoDispose
    .family<WeatherSupport?, String>((ref, userId) async {
      final timer = Timer(const Duration(minutes: 2), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      final json = await Supabase.instance.client.rpc('weather_driver_status');
      return json is Map<String, dynamic>
          ? WeatherSupport.fromJson(json)
          : null;
    });

class DriverWeatherSupportCard extends ConsumerWidget {
  const DriverWeatherSupportCard({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(driverWeatherSupportProvider(userId)).valueOrNull;
    if (weather == null) return const SizedBox.shrink();
    final description = weather.amount > 0
        ? 'Sàn hỗ trợ +${formatVnd(weather.amount)} cho đơn đủ điều kiện. '
              'Xem mức áp dụng trên lời mời nhận đơn.'
        : weather.condition == WeatherCondition.stale
        ? 'Khoản hỗ trợ đã chốt trên lời mời vẫn có hiệu lực.'
        : 'Hiện chưa có mức hỗ trợ cho lời mời mới tại khu vực.';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: weather.condition == WeatherCondition.heat
            ? DriverColors.accentLight
            : DriverColors.bgCard,
        borderRadius: DriverRadius.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(switch (weather.condition) {
            WeatherCondition.heat => Icons.wb_sunny_outlined,
            WeatherCondition.rain ||
            WeatherCondition.lightRain => Icons.water_drop_outlined,
            WeatherCondition.storm => Icons.thunderstorm_outlined,
            _ => Icons.cloud_outlined,
          }, color: DriverColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(weather.condition.label, style: AppTextStyles.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(description, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
