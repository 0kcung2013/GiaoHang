import 'package:flutter/material.dart';

class BusinessInviteDialog extends StatefulWidget {
  const BusinessInviteDialog({super.key, required this.send});
  final Future<void> Function(String email) send;

  @override
  State<BusinessInviteDialog> createState() => _BusinessInviteDialogState();
}

class _BusinessInviteDialogState extends State<BusinessInviteDialog> {
  final _email = TextEditingController();
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final value = _email.text.trim();
    if (!_emailPattern.hasMatch(value) || value.length > 254) {
      setState(() => _error = 'Nhập email hợp lệ.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.send(value);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Không gửi được lời mời. Kiểm tra email và thử lại.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Mời nhân viên'),
      content: SizedBox(
        width: 400,
        child: TextField(
          autofocus: true,
          controller: _email,
          readOnly: _busy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
          decoration: InputDecoration(
            labelText: 'Email tài khoản nhân viên',
            hintText: 'ten@doanhnghiep.vn',
            prefixIcon: const Icon(Icons.mail_outline_rounded),
            errorText: _error,
            errorMaxLines: 2,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _busy ? null : _send,
          child: Text(_busy ? 'Đang gửi…' : 'Tạo lời mời'),
        ),
      ],
    ),
  );
}
