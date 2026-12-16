import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../support_orders/utils/support_order_ui.dart';
import '../support_reviews/twin/review_hud_theme.dart';
import 'goods_recovery_repository.dart';

String recoveryDate(Object? value) {
  final time = value is DateTime ? value : DateTime.tryParse('$value');
  return time == null ? '—' : SupportOrderUi.formatDateTime(time);
}

String recoveryStatus(RecoveryRow row) {
  if (row['appeal_state'] == 'pending') {
    return row['appeal_reviewed_at'] == null
        ? 'Kháng cáo chờ CSKH'
        : 'Kháng cáo chờ Admin duyệt';
  }
  return goodsRecoveryAppealLabel(row['appeal_state']) ??
      (row['approved_at'] == null ? 'Chờ duyệt' : 'Đã duyệt');
}

class RecoveryStatusChip extends StatelessWidget {
  const RecoveryStatusChip(this.row, {this.count, super.key});
  final RecoveryRow row;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final appeal = row['appeal_state'];
    final (background, foreground, border, icon) = switch (appeal) {
      'pending' => (
        dark
            ? ReviewHudColors.amber.withValues(alpha: 0.14)
            : colors.tertiaryContainer,
        dark ? ReviewHudColors.amber : colors.onTertiaryContainer,
        dark
            ? ReviewHudColors.amber.withValues(alpha: 0.45)
            : Colors.transparent,
        Icons.flag_outlined,
      ),
      'revoked' => (
        dark
            ? ReviewHudColors.red.withValues(alpha: 0.14)
            : colors.errorContainer,
        dark ? ReviewHudColors.red : colors.onErrorContainer,
        dark ? ReviewHudColors.red.withValues(alpha: 0.45) : Colors.transparent,
        Icons.cancel_outlined,
      ),
      'reduced' => (
        dark
            ? ReviewHudColors.violet.withValues(alpha: 0.15)
            : colors.secondaryContainer,
        dark ? ReviewHudColors.violet : colors.onSecondaryContainer,
        dark
            ? ReviewHudColors.violet.withValues(alpha: 0.45)
            : Colors.transparent,
        Icons.tune_rounded,
      ),
      _ when row['approved_at'] == null => (
        dark
            ? ReviewHudColors.blue.withValues(alpha: 0.14)
            : colors.secondaryContainer,
        dark ? ReviewHudColors.blue : colors.onSecondaryContainer,
        dark
            ? ReviewHudColors.blue.withValues(alpha: 0.45)
            : Colors.transparent,
        Icons.schedule_outlined,
      ),
      _ => (
        dark
            ? ReviewHudColors.emerald.withValues(alpha: 0.14)
            : colors.surfaceContainerHighest,
        dark ? ReviewHudColors.emerald : colors.onSurface,
        dark
            ? ReviewHudColors.emerald.withValues(alpha: 0.45)
            : Colors.transparent,
        Icons.fact_check_outlined,
      ),
    };
    final label = count == null
        ? recoveryStatus(row)
        : '$count kháng cáo hồ sơ tôi lập';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GoodsRecoveryForm extends StatefulWidget {
  const GoodsRecoveryForm({
    super.key,
    required this.repository,
    required this.order,
    required this.data,
    required this.onSave,
    required this.saving,
  });

  final GoodsRecoveryRepository repository;
  final String order;
  final RecoveryRow data;
  final Future<void> Function(RecoveryRow) onSave;
  final bool saving;

  @override
  State<GoodsRecoveryForm> createState() => _GoodsRecoveryFormState();
}

class _GoodsRecoveryFormState extends State<GoodsRecoveryForm> {
  final _key = GlobalKey<FormState>();
  late final _case = widget.data['case'] as RecoveryRow?;
  late final _custodians = List<RecoveryRow>.from(
    widget.data['custodians'] as List,
  );
  late String _driver =
      _custodians.firstWhere(
            (driver) => driver['id'] == _case?['driver_id'],
            orElse: () => _custodians.first,
          )['id']
          as String;
  late String _category = _case?['category'] as String? ?? 'missing';
  late String _measure = _case?['measure'] as String? ?? 'warning';
  late final _loss = TextEditingController(
    text: _case?['loss_amount']?.toString(),
  );
  late final _points = TextEditingController(
    text: _case?['points']?.toString() ?? '2',
  );
  late final _days = TextEditingController(
    text: _case?['lock_days']?.toString() ?? '3',
  );
  late final _reason = TextEditingController(text: _case?['reason'] as String?);
  late DateTime _occurred = DateTime.parse(
    (_case?['occurred_at'] ??
            widget.data['pickup_at'] ??
            widget.data['created_at'])
        as String,
  );
  late Future<int> _priorPoints = widget.repository.driverPoints(
    widget.order,
    _driver,
  );

  @override
  void dispose() {
    _loss.dispose();
    _points.dispose();
    _days.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _selectTime() async {
    final day = VietnamTime.toWallClock(_occurred);
    final now = VietnamTime.toWallClock(DateTime.now());
    final start = VietnamTime.toWallClock(
      DateTime.parse(widget.data['created_at'] as String),
    );
    final date = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: start,
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(day),
    );
    if (time == null || !mounted) return;
    setState(
      () => _occurred = DateTime.utc(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ).subtract(const Duration(hours: 7)),
    );
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    widget.onSave({
      'p_order': widget.order,
      'p_driver': _driver,
      'p_version': _case?['version'],
      'p_category': _category,
      'p_reason': _reason.text.trim(),
      'p_occurred': _occurred.toUtc().toIso8601String(),
      'p_points': int.parse(_points.text),
      'p_measure': _measure,
      'p_days': _measure == 'lock' ? int.parse(_days.text) : 0,
      'p_loss': int.parse(_loss.text),
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gross = goodsRecoveryGross(int.tryParse(_loss.text) ?? 0, _category);
    final goodsValue = widget.data['goods_value'] as int;
    final pointValue = int.tryParse(_points.text) ?? 0;
    final expired = !_occurred
        .add(const Duration(days: 14))
        .isAfter(DateTime.now());
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text('Lập đề xuất xử lý', style: theme.textTheme.titleLarge),
          DropdownButtonFormField<String>(
            initialValue: _driver,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tài xế giữ hàng'),
            items: [
              for (final driver in _custodians)
                DropdownMenuItem(
                  value: driver['id'] as String,
                  child: Text(driver['name'] as String),
                ),
            ],
            onChanged: widget.saving || _case?['driver_ticket_id'] != null
                ? null
                : (value) {
                    setState(() {
                      _driver = value!;
                      _priorPoints = widget.repository.driverPoints(
                        widget.order,
                        _driver,
                      );
                    });
                  },
          ),
          OutlinedButton.icon(
            onPressed: widget.saving ? null : _selectTime,
            icon: const Icon(Icons.event_outlined),
            label: Text('Phát sinh · ${recoveryDate(_occurred)} (GMT+7)'),
          ),
          DropdownButtonFormField<String>(
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kết luận về hàng hóa',
            ),
            items: [
              for (final option in goodsRecoveryCategories.entries)
                DropdownMenuItem(value: option.key, child: Text(option.value)),
            ],
            onChanged: widget.saving
                ? null
                : (value) => setState(() {
                    _category = value!;
                    _points.text = switch (value) {
                      'damaged' => '1',
                      'appropriation' => '10',
                      _ => '2',
                    };
                    _measure = value == 'appropriation' ? 'lock' : 'warning';
                    _days.text = '3';
                  }),
          ),
          RecoveryNumberField(
            label: 'Thiệt hại đã xác minh (đ)',
            controller: _loss,
            minimum: 1,
            maximum: goodsValue > 0 ? goodsValue : 999999999999,
            onChanged: (_) => setState(() {}),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: AppRadius.md,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _category == 'appropriation'
                        ? 'Truy thu đề xuất · 150%'
                        : 'Truy thu đề xuất · 100%',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    formatVnd(gross),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          RecoveryNumberField(
            label: 'Điểm vi phạm',
            controller: _points,
            minimum: 0,
            maximum: 100,
            onChanged: (_) => setState(() {}),
          ),
          FutureBuilder<int>(
            future: _priorPoints,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final total = snapshot.data! + (expired ? 0 : pointValue);
              return Text(
                'Điểm hiệu lực sau duyệt · ${snapshot.data} → $total'
                '${total >= 10 ? '\nGợi ý khóa nhận đơn mới 3 ngày.' : ''}',
              );
            },
          ),
          DropdownButtonFormField<String>(
            key: ValueKey(_category),
            initialValue: _measure,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Biện pháp'),
            items: [
              for (final option in goodsRecoveryMeasures.entries)
                DropdownMenuItem(value: option.key, child: Text(option.value)),
            ],
            onChanged: widget.saving
                ? null
                : (value) => setState(() {
                    _measure = value!;
                    if (_measure == 'lock' && _days.text == '0') {
                      _days.text = '3';
                    }
                  }),
          ),
          if (_measure == 'lock') ...[
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final days in ['1', '3', '7'])
                  ChoiceChip(
                    label: Text('$days ngày'),
                    selected: _days.text == days,
                    onSelected: widget.saving
                        ? null
                        : (_) => setState(() => _days.text = days),
                  ),
              ],
            ),
            RecoveryNumberField(
              label: 'Số ngày khóa',
              controller: _days,
              minimum: 1,
              maximum: 30,
              onChanged: (_) => setState(() {}),
            ),
            if (expired)
              const Text('Điểm đã hết hạn. Hãy chọn nhắc nhở hoặc cảnh cáo.'),
          ],
          TextFormField(
            controller: _reason,
            minLines: 3,
            maxLines: 5,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Căn cứ kết luận và lý do chọn biện pháp',
              alignLabelWithHint: true,
            ),
            validator: (value) =>
                value!.trim().isEmpty ? 'Nhập căn cứ xử lý.' : null,
          ),
          FilledButton.icon(
            onPressed: widget.saving || (expired && _measure == 'lock')
                ? null
                : _save,
            icon: const Icon(Icons.send_outlined),
            label: const Text('Lưu đề xuất'),
          ),
        ],
      ),
    );
  }
}

class RecoveryNumberField extends StatelessWidget {
  const RecoveryNumberField({
    super.key,
    required this.label,
    required this.controller,
    required this.minimum,
    required this.maximum,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final int minimum;
  final int maximum;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(12),
    ],
    decoration: InputDecoration(labelText: label),
    onChanged: onChanged,
    validator: (value) {
      final parsed = int.tryParse(value ?? '');
      return parsed == null || parsed < minimum || parsed > maximum
          ? 'Nhập giá trị từ $minimum đến $maximum.'
          : null;
    },
  );
}
