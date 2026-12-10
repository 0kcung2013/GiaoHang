import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminWeatherProvince {
  AdminWeatherProvince.fromJson(Map<String, dynamic> json)
    : code = json['province_code'] as String,
      name = json['province_name'] as String,
      lat = (json['lat'] as num).toDouble(),
      lng = (json['lng'] as num).toDouble(),
      weather = WeatherSupport.fromJson(
        json['sample'] as Map<String, dynamic>? ?? const {},
      ),
      amount = (json['amount'] as num).toInt(),
      committed = (json['committed'] as num).toInt(),
      paid = (json['paid'] as num).toInt(),
      sourceEnabled = json['source_enabled'] == true,
      _program = json['program'] as Map<String, dynamic>;

  final Map<String, dynamic> _program;
  final String code, name;
  final double lat, lng;
  final WeatherSupport weather;
  final int amount, committed, paid;
  final bool sourceEnabled;

  bool get enabled => _program['enabled'] == true;
  int get rain => (_program['rain'] as num).toInt();
  int get heat => (_program['heat'] as num).toInt();
  int get cap => (_program['cap'] as num).toInt();

  String get subtitle => switch ((sourceEnabled, enabled, amount)) {
    (false, _, _) => 'Nguồn thời tiết chưa bật',
    (true, false, _) => '${weather.condition.label} · Hỗ trợ đang tắt',
    (true, true, > 0) when committed + amount <= cap =>
      '${weather.condition.label} · +${formatVnd(amount)}/đơn đủ điều kiện',
    (true, true, > 0) => '${weather.condition.label} · Đã chạm trần hỗ trợ',
    _ => weather.condition.label,
  };
}

class AdminWeatherProgramDialog extends StatefulWidget {
  const AdminWeatherProgramDialog({required this.province, super.key});

  final AdminWeatherProvince province;

  @override
  State<AdminWeatherProgramDialog> createState() =>
      _AdminWeatherProgramDialogState();
}

class _AdminWeatherProgramDialogState extends State<AdminWeatherProgramDialog> {
  final _form = GlobalKey<FormState>();
  late bool _enabled = widget.province.enabled;
  late final _rain = TextEditingController(text: '${widget.province.rain}');
  late final _heat = TextEditingController(text: '${widget.province.heat}');
  late final _cap = TextEditingController(text: '${widget.province.cap}');
  final _reason = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_rain, _heat, _cap, _reason]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final rain = int.parse(_rain.text);
    final heat = int.parse(_heat.text);
    final cap = int.parse(_cap.text);
    if (cap < rain || cap < heat) {
      setState(() => _error = 'Trần ngày phải đủ chi ít nhất một đơn.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.rpc<void>(
        'weather_set_program',
        params: {
          'p_province': widget.province.code,
          'p_enabled': _enabled,
          'p_rain': rain,
          'p_heat': heat,
          'p_cap': cap,
          'p_reason': _reason.text.trim(),
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Không lưu được cấu hình hỗ trợ. Thử lại.';
      });
    }
  }

  Widget _money(TextEditingController controller, String label, int max) =>
      TextFormField(
        controller: controller,
        enabled: !_saving,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, suffixText: 'đ'),
        validator: (value) {
          final amount = int.tryParse(value ?? '');
          return amount != null && amount >= 0 && amount <= max
              ? null
              : 'Nhập số tiền nguyên từ 0 đến ${formatVnd(max)}.';
        },
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Hỗ trợ thời tiết · ${widget.province.name}'),
    scrollable: true,
    content: SizedBox(
      width: 400,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bật hỗ trợ'),
              value: _enabled,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _enabled = value),
            ),
            _money(_rain, 'Mưa vừa hoặc lớn', 100000),
            _money(_heat, 'Nắng gắt (cảm nhận từ 40°C)', 100000),
            _money(_cap, 'Trần ngân sách mỗi ngày', 100000000),
            TextFormField(
              controller: _reason,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Lý do thay đổi'),
              maxLength: 300,
              validator: (value) => (value ?? '').trim().length >= 3
                  ? null
                  : 'Nhập ít nhất 3 ký tự.',
            ),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(onPressed: _saving ? null : _save, child: const Text('Lưu')),
    ],
  );
}
