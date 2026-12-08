import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BusinessOrderSupportDialog extends StatefulWidget {
  const BusinessOrderSupportDialog({super.key, required this.send});

  final Future<void> Function(String subject, String message) send;

  @override
  State<BusinessOrderSupportDialog> createState() =>
      _BusinessOrderSupportDialogState();
}

class _BusinessOrderSupportDialogState
    extends State<BusinessOrderSupportDialog> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController(), _message = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !_form.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.send(_subject.text.trim(), _message.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error =
            error is PostgrestException &&
                error.message == 'CUSTOMER_ORDER_FEEDBACK_EXPIRED'
            ? 'Thời hạn gửi yêu cầu cho đơn đã giao là 7 ngày.'
            : 'Chưa gửi được yêu cầu. Hãy thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: AlertDialog(
      title: const Text('Yêu cầu hỗ trợ đơn hàng'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _subject,
                  enabled: !_sending,
                  maxLength: 160,
                  decoration: const InputDecoration(labelText: 'Tiêu đề'),
                  textInputAction: TextInputAction.next,
                  validator: (value) => (value?.trim().length ?? 0) < 3
                      ? 'Nhập ít nhất 3 ký tự.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _message,
                  enabled: !_sending,
                  minLines: 3,
                  maxLines: 7,
                  maxLength: 4000,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value?.trim().isNotEmpty == true
                      ? null
                      : 'Nhập nội dung cần hỗ trợ.',
                ),
                if (_error case final error?)
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context),
          child: const Text('Đóng'),
        ),
        FilledButton(
          onPressed: _sending ? null : _submit,
          child: Text(_sending ? 'Đang gửi…' : 'Gửi yêu cầu'),
        ),
      ],
    ),
  );
}
