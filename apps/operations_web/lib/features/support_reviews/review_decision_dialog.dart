import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../support/widgets/support_work_theme.dart';
import 'support_review_labels.dart';
import 'support_review_repository.dart';
import 'twin/review_hud_theme.dart';

typedef ReviewSave = Future<void> Function(ReviewRow fields);

class ReviewDecisionDialog extends StatefulWidget {
  const ReviewDecisionDialog({
    required this.item,
    required this.save,
    this.refreshQuote,
    super.key,
  });

  final ReviewRow item;
  final ReviewSave save;
  final Future<ReviewRow?> Function()? refreshQuote;

  @override
  State<ReviewDecisionDialog> createState() => _ReviewDecisionDialogState();
}

class _ReviewDecisionDialogState extends State<ReviewDecisionDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _points = TextEditingController();
  final _amount = TextEditingController();
  late String _category = widget.item['category'] as String;
  String? _outcome;
  bool _saving = false;
  bool _preview = false;
  bool _driverResponsible = false;
  String? _error;
  bool _quoteChanged = false;
  late Map _wallet = widget.item['wallet'] as Map? ?? const {};

  bool get _canAssignResponsibility =>
      _outcome == 'confirmed' &&
      widget.item['direction'] == 'customer_to_driver';
  bool get _canRecordPoints => _canAssignResponsibility && _driverResponsible;
  bool get _canRecordLoss =>
      _canRecordPoints &&
      (_category == 'missing_goods' || _category == 'damaged_goods');
  int get _loss => _canRecordLoss ? int.tryParse(_amount.text) ?? 0 : 0;
  int get _held => (_wallet['held'] as num?)?.toInt() ?? 0;
  int get _balance => (_wallet['balance'] as num?)?.toInt() ?? 0;
  int get _credited => (_wallet['credited'] as num?)?.toInt() ?? 0;
  int get _extra => math.max(0, _loss - _credited);

  @override
  void dispose() {
    _reason.dispose();
    _points.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_loss > 0 && !_preview) {
      setState(() => _preview = true);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save({
        'p_value': _outcome,
        'p_category': _category,
        'p_reason': _reason.text.trim(),
        'p_points': _canRecordPoints ? int.parse(_points.text) : null,
        'p_loss': _loss,
        if (_loss > 0) 'p_balance': _balance,
        if (_loss > 0) 'p_credited': _credited,
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = reviewError(error);
          _quoteChanged = error.toString().contains('REVIEW_WALLET_CHANGED');
        });
      }
    }
  }

  Future<void> _reloadQuote() async {
    setState(() => _saving = true);
    try {
      final row = await widget.refreshQuote!();
      if (!mounted) return;
      setState(() {
        _quoteChanged = false;
        if (row == null ||
            row['review_version'] != widget.item['review_version']) {
          _error = 'Hồ sơ đã thay đổi. Mở lại hồ sơ để xem kết luận hiện tại.';
          return;
        }
        _wallet = row['wallet'] as Map? ?? const {};
        _preview = false;
        _error = 'Đã tải lại số dư. Kiểm tra lại trước khi xác nhận.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được số dư. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: isDark
          ? reviewHudThemeData(Theme.of(context))
          : supportWorkThemeData(Theme.of(context)),
      child: AlertDialog(
      title: Text(_preview ? 'Xác nhận bồi hoàn' : 'Kết luận xử lý'),
      scrollable: true,
      content: SizedBox(
        width: 490,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_preview) ...[
                Text(
                  'Đơn ${widget.item['tracking_code']} · ${widget.item['recipient_name'] ?? 'Tài xế'}',
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Thiệt hại được xác minh: ${reviewMoney(_loss)}'),
                Text(
                  'Khách đã nhận theo sổ COD/sự cố: ${reviewMoney(_credited)}',
                ),
                Text('Ghi nợ thêm: ${reviewMoney(_extra)}'),
                Text(
                  'Ví khả dụng: ${reviewMoney(_balance)} → ${reviewMoney(_balance - _extra)}',
                  style: isDark
                      ? AppTextStyles.labelLarge
                      : SupportWorkText.sans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                ),
                if (_extra > 0)
                  const Text(
                    'Khoản chi thêm cho khách sẽ ở trạng thái Chờ chi trả.',
                  ),
              ] else ...[
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _outcome,
                  decoration: const InputDecoration(labelText: 'Kết quả'),
                  items: [
                    for (final option in reviewOutcomes.entries)
                      DropdownMenuItem(
                        value: option.key,
                        child: Text(option.value),
                      ),
                  ],
                  onChanged: (value) => setState(() => _outcome = value),
                  validator: (value) =>
                      value == null ? 'Chọn kết quả xử lý.' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Lý do phản ánh',
                  ),
                  items: [
                    for (final option in reviewCategories.entries)
                      DropdownMenuItem(
                        value: option.key,
                        child: Text(option.value),
                      ),
                  ],
                  onChanged: (value) => setState(() => _category = value!),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _reason,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Kết luận và căn cứ đã xác minh',
                    helperText:
                        'Chỉ nhập nội dung có thể chia sẻ với người liên quan.',
                    helperMaxLines: 2,
                  ),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Nhập căn cứ xác minh.' : null,
                ),
                if (_canAssignResponsibility)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Đã xác minh tài xế chịu trách nhiệm'),
                    value: _driverResponsible,
                    onChanged: (value) =>
                        setState(() => _driverResponsible = value ?? false),
                  ),
                if (_canRecordPoints) ...[
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _points,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Điểm vi phạm (0 nếu miễn)',
                    ),
                    validator: (value) {
                      final points = int.tryParse(value ?? '');
                      return points == null || points > 2147483647
                          ? 'Nhập số điểm hợp lệ.'
                          : null;
                    },
                  ),
                ],
                if (_canRecordLoss) ...[
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Thiệt hại đã xác minh (₫)',
                      helperText:
                          'Giá trị hàng theo đơn ${reviewMoney(widget.item['goods_value'] as int)}',
                      helperMaxLines: 2,
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      if (value == null || value.isEmpty) return null;
                      final amount = int.tryParse(value);
                      if (amount == null ||
                          amount > (widget.item['goods_value'] as int)) {
                        return 'Số tiền vượt giá trị hàng theo đơn.';
                      }
                      if (amount > 0 && _held > 0) {
                        return 'Đơn còn tiền giữ. Đối soát trong Sự cố trước.';
                      }
                      return null;
                    },
                  ),
                ],
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    _error!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark
                          ? ReviewHudColors.red
                          : SupportWorkColors.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving
              ? null
              : () {
                  if (_preview) {
                    setState(() {
                      _preview = false;
                      _error = null;
                    });
                  } else {
                    Navigator.of(context).pop();
                  }
                },
          child: Text(_preview ? 'Quay lại' : 'Hủy'),
        ),
        FilledButton(
          onPressed: _saving
              ? null
              : _quoteChanged && widget.refreshQuote != null
              ? _reloadQuote
              : _submit,
          child: Text(
            _saving
                ? 'Đang lưu…'
                : _quoteChanged && widget.refreshQuote != null
                ? 'Tải lại số dư'
                : _preview
                ? 'Xác nhận và lưu'
                : _loss > 0
                ? 'Xem bồi hoàn'
                : 'Lưu kết luận',
          ),
        ),
      ],
    ),
  );
  }
}

class ReviewActionDialog extends StatefulWidget {
  const ReviewActionDialog({
    required this.title,
    required this.save,
    this.choices = const {},
    this.points = false,
    this.initialChoice,
    super.key,
  });
  final String title;
  final ReviewSave save;
  final Map<String, String> choices;
  final bool points;
  final String? initialChoice;

  @override
  State<ReviewActionDialog> createState() => _ReviewActionDialogState();
}

class _ReviewActionDialogState extends State<ReviewActionDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _points = TextEditingController();
  late String? _choice = widget.initialChoice;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _points.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save({
        'p_reason': _reason.text.trim(),
        if (_choice != null) 'p_value': _choice,
        if (widget.points) 'p_points': int.parse(_points.text),
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = reviewError(error);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: isDark
          ? reviewHudThemeData(Theme.of(context))
          : supportWorkThemeData(Theme.of(context)),
      child: AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 450,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.choices.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _choice,
                  decoration: const InputDecoration(
                    labelText: 'Chọn phương án',
                  ),
                  items: [
                    for (final choice in widget.choices.entries)
                      DropdownMenuItem(
                        value: choice.key,
                        child: Text(choice.value),
                      ),
                  ],
                  onChanged: (value) => _choice = value,
                  validator: (value) =>
                      value == null ? 'Chọn một phương án.' : null,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (widget.points) ...[
                TextFormField(
                  controller: _points,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Điểm mới (0 nếu miễn)',
                  ),
                  validator: (value) {
                    final points = int.tryParse(value ?? '');
                    return points == null || points > 2147483647
                        ? 'Nhập số điểm hợp lệ.'
                        : null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                controller: _reason,
                minLines: 2,
                maxLines: 5,
                maxLength: 2000,
                decoration: const InputDecoration(labelText: 'Lý do và căn cứ'),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Nhập lý do.' : null,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    _error!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark
                          ? ReviewHudColors.red
                          : SupportWorkColors.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Đang lưu…' : 'Lưu thay đổi'),
        ),
      ],
    ),
  );
  }
}
