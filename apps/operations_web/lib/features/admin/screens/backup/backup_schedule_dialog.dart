import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const backupFrequencies = {
  'daily': 'Hằng ngày',
  'weekly': 'Hằng tuần',
  'monthly': 'Hằng tháng',
};

const backupWeekdays = {
  1: 'Thứ Hai',
  2: 'Thứ Ba',
  3: 'Thứ Tư',
  4: 'Thứ Năm',
  5: 'Thứ Sáu',
  6: 'Thứ Bảy',
  7: 'Chủ nhật',
};

String backupClock(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

class BackupScheduleDialog extends StatefulWidget {
  const BackupScheduleDialog({super.key, required this.schedule});
  final Map<String, dynamic> schedule;

  @override
  State<BackupScheduleDialog> createState() => _BackupScheduleDialogState();
}

class _BackupScheduleDialogState extends State<BackupScheduleDialog> {
  late bool enabled = widget.schedule['enabled'] as bool;
  late String frequency = widget.schedule['frequency'] as String;
  late int minute = widget.schedule['minute_of_day'] as int;
  late int day = (widget.schedule['calendar_day'] as int?) ?? 1;
  bool saving = false;
  String? error;

  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'save_backup_schedule',
        params: {
          'p_enabled': enabled,
          'p_frequency': frequency,
          'p_minute': minute,
          'p_day': frequency == 'daily' ? null : day,
          'p_expected_updated_at': widget.schedule['updated_at'],
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (exception) {
      if (!mounted) return;
      if (exception.code == 'PT409') {
        Navigator.pop(context, false);
        return;
      }
      setState(() => error = 'Không lưu được lịch. Vui lòng thử lại.');
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Không lưu được lịch. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (mounted && time != null) {
      setState(() => minute = time.hour * 60 + time.minute);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Lịch sao lưu tự động'),
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    scrollable: true,
    content: SizedBox(
      width: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Bật lịch sao lưu'),
            value: enabled,
            onChanged: saving
                ? null
                : (value) => setState(() => enabled = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: frequency,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tần suất'),
            items: [
              for (final item in backupFrequencies.entries)
                DropdownMenuItem(value: item.key, child: Text(item.value)),
            ],
            onChanged: saving
                ? null
                : (value) => setState(() {
                    frequency = value!;
                    day = 1;
                  }),
          ),
          if (frequency != 'daily') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey(frequency),
              initialValue: day,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: frequency == 'weekly'
                    ? 'Thứ trong tuần'
                    : 'Ngày trong tháng',
                helperText: frequency == 'monthly'
                    ? 'Tháng ngắn hơn sẽ chạy vào ngày cuối tháng.'
                    : null,
                helperMaxLines: 2,
              ),
              items: [
                if (frequency == 'weekly')
                  for (final item in backupWeekdays.entries)
                    DropdownMenuItem(value: item.key, child: Text(item.value))
                else
                  for (var value = 1; value <= 31; value++)
                    DropdownMenuItem(
                      value: value,
                      child: Text(
                        value == 31 ? 'Ngày cuối tháng' : 'Ngày $value',
                      ),
                    ),
              ],
              onChanged: saving
                  ? null
                  : (value) => setState(() => day = value!),
            ),
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: saving ? null : pickTime,
              icon: const Icon(Icons.schedule_outlined),
              label: Text('${backupClock(minute)} · Giờ Việt Nam'),
            ),
          ),
          if (error != null) Text(error!),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(saving ? 'Đang lưu…' : 'Lưu lịch'),
      ),
    ],
  );
}
