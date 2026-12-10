enum WeatherCondition {
  rain,
  lightRain,
  heat,
  storm,
  clear,
  stale;

  static WeatherCondition parse(Object? value) => switch (value) {
    'rain' => rain,
    'light_rain' => lightRain,
    'heat' => heat,
    'storm' => storm,
    'clear' => clear,
    _ => stale,
  };

  String get code => this == lightRain ? 'light_rain' : name;

  String get label => switch (this) {
    rain => 'Mưa vừa hoặc lớn',
    lightRain => 'Mưa nhẹ',
    heat => 'Nắng gắt',
    storm => 'Dông',
    clear => 'Thời tiết bình thường',
    stale => 'Chờ cập nhật thời tiết',
  };

  String get supportLabel => switch (this) {
    rain => 'Hỗ trợ mưa từ sàn',
    heat => 'Hỗ trợ nắng gắt từ sàn',
    _ => 'Hỗ trợ thời tiết từ sàn',
  };
}

class WeatherSupport {
  const WeatherSupport({
    required this.condition,
    this.amount = 0,
    this.observedAt,
    this.temperature,
    this.provinceCode,
    this.driverId,
    this.state,
  });

  factory WeatherSupport.fromJson(Map<String, dynamic> json) => WeatherSupport(
    condition: WeatherCondition.parse(json['condition']),
    amount: (json['amount'] as num?)?.toInt() ?? 0,
    observedAt: DateTime.tryParse(json['observed_at']?.toString() ?? ''),
    temperature: (json['temperature'] as num?)?.toDouble(),
    provinceCode: json['province_code'] as String?,
    driverId: json['driver_id'] as String?,
    state: json['state'] as String?,
  );

  final WeatherCondition condition;
  final int amount;
  final DateTime? observedAt;
  final double? temperature;
  final String? provinceCode, driverId, state;

  Map<String, dynamic> toJson() => {
    'condition': condition.code,
    'amount': amount,
    'observed_at': observedAt?.toIso8601String(),
    'temperature': temperature,
    'province_code': provinceCode,
    'driver_id': driverId,
    'state': state,
  };
}
