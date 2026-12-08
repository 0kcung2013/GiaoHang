import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'goods_recovery_form.dart';
import 'goods_recovery_repository.dart';

class GoodsRecoveryAppealDecision extends StatefulWidget {
  const GoodsRecoveryAppealDecision({
    super.key,
    required this.row,
    required this.revoke,
    required this.propose,
    required this.proposal,
  });
  final RecoveryRow row;
  final bool revoke;
  final bool propose;
  final RecoveryRow? proposal;
  @override
  State<GoodsRecoveryAppealDecision> createState() =>
      _GoodsRecoveryAppealDecisionState();
}

class _GoodsRecoveryAppealDecisionState
    extends State<GoodsRecoveryAppealDecision> {
  final _form = GlobalKey<FormState>();
  late final _reason = TextEditingController(
    text: widget.proposal?['reason'] as String?,
  );
  late final _due = TextEditingController(
    text: '${widget.proposal?['due'] ?? widget.row['amount_due']}',
  );
  late final _points = TextEditingController(
    text: '${widget.proposal?['points'] ?? widget.row['points']}',
  );
  late final _days = TextEditingController(
    text: '${widget.proposal?['days'] ?? widget.row['lock_days']}',
  );
  late String _result = widget.revoke
      ? 'revoked'
      : widget.proposal?['outcome'] as String? ?? 'upheld';

  @override
  void dispose() {
    _reason.dispose();
    _due.dispose();
    _points.dispose();
    _days.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.revoke
          ? 'Hủy quyết định truy thu'
          : widget.propose
          ? 'Xử lý kháng cáo'
          : 'Duyệt kháng cáo',
    ),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.md,
          children: [
            if (!widget.revoke)
              DropdownButtonFormField<String>(
                initialValue: _result,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kết quả'),
                items: const [
                  DropdownMenuItem(
                    value: 'upheld',
                    child: Text('Giữ nguyên quyết định'),
                  ),
                  DropdownMenuItem(
                    value: 'reduced',
                    child: Text('Giảm mức xử lý'),
                  ),
                  DropdownMenuItem(
                    value: 'revoked',
                    child: Text('Hủy quyết định truy thu'),
                  ),
                ],
                onChanged: (value) => setState(() => _result = value!),
              ),
            if (_result == 'reduced') ...[
              RecoveryNumberField(
                label: 'Số phải thu sau khi giảm (đ)',
                controller: _due,
                minimum: 0,
                maximum: widget.row['amount_due'] as int,
              ),
              RecoveryNumberField(
                label: 'Điểm sau khi giảm',
                controller: _points,
                minimum: 0,
                maximum: widget.row['points'] as int,
              ),
              RecoveryNumberField(
                label: 'Tổng số ngày khóa sau khi giảm',
                controller: _days,
                minimum: 0,
                maximum: widget.row['lock_days'] as int,
              ),
              const Text(
                'Hệ thống hoàn khoản thu thừa và tính thời gian khóa đã chấp hành.',
              ),
            ],
            if (_result == 'revoked')
              const Text(
                'Hoàn toàn bộ số tiền đã trừ, gỡ điểm và dừng khóa của hồ sơ này.',
              ),
            TextFormField(
              controller: _reason,
              minLines: 2,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Lý do quyết định'),
              validator: (value) =>
                  value!.trim().isEmpty ? 'Nhập lý do quyết định.' : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Quay lại'),
      ),
      FilledButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, (
            _result,
            <String, dynamic>{
              'p_reason': _reason.text.trim(),
              if (_result == 'reduced') ...{
                'p_due': int.parse(_due.text),
                'p_points': int.parse(_points.text),
                'p_days': int.parse(_days.text),
              },
            },
          ));
        },
        child: Text(widget.propose ? 'Gửi Admin duyệt' : 'Lưu kết quả'),
      ),
    ],
  );
}
