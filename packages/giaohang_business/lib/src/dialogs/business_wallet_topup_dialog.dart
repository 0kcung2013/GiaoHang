import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:url_launcher/url_launcher.dart';

import '../business_format.dart';
import '../data/business_repository.dart';

class BusinessWalletTopupDialog extends StatefulWidget {
  const BusinessWalletTopupDialog({
    super.key,
    required this.repository,
    required this.onCheckout,
    required this.onCredited,
    this.checkout,
  });

  final BusinessRepository repository;
  final ValueChanged<BusinessWalletCheckout?> onCheckout;
  final VoidCallback onCredited;
  final BusinessWalletCheckout? checkout;

  @override
  State<BusinessWalletTopupDialog> createState() =>
      _BusinessWalletTopupDialogState();
}

class _BusinessWalletTopupDialogState extends State<BusinessWalletTopupDialog> {
  final _amount = TextEditingController();
  BusinessWalletLimits? _limits;
  BusinessWalletCheckout? _checkout;
  Timer? _watch;
  bool _loading = false,
      _creating = false,
      _checking = false,
      _credited = false;
  String? _error;

  int get _value => int.tryParse(_amount.text.replaceAll('.', '')) ?? 0;
  bool get _expired => _checkout?.expiresAt.isBefore(DateTime.now()) == true;

  @override
  void initState() {
    super.initState();
    _checkout = widget.checkout;
    if (_checkout == null) {
      _loadLimits();
    } else {
      _watchCheckout();
    }
  }

  @override
  void dispose() {
    _watch?.cancel();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _loadLimits() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final limits = await widget.repository.walletLimits();
      if (!mounted) return;
      _amount.text = formatVndDigits(
        200000.clamp(limits.minimum, limits.maximum),
      );
      setState(() => _limits = limits);
    } catch (_) {
      if (mounted) setState(() => _error = 'Chưa tải được hạn mức nạp ví.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final limits = _limits;
    if (_creating ||
        limits == null ||
        _value < limits.minimum ||
        _value > limits.maximum)
      return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final checkout = await widget.repository.createWalletTopup(_value);
      if (!mounted) return;
      setState(() => _checkout = checkout);
      widget.onCheckout(checkout);
      _watchCheckout();
    } on BusinessWalletException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Chưa tạo được liên kết payOS. Hãy thử lại.');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _watchCheckout() {
    _watch?.cancel();
    unawaited(_check());
    _watch = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_check()),
    );
  }

  Future<void> _check({bool manual = false}) async {
    final checkout = _checkout;
    if (checkout == null || _checking || _credited) return;
    setState(() {
      _checking = true;
      if (manual) _error = null;
    });
    try {
      final paid = await widget.repository.walletTopupCompleted(
        checkout.reference,
      );
      if (!mounted || _checkout != checkout) return;
      if (paid) {
        _watch?.cancel();
        setState(() {
          _credited = true;
          _error = null;
        });
        widget.onCheckout(null);
        widget.onCredited();
      }
    } catch (_) {
      if (mounted && manual)
        setState(() => _error = 'Chưa kiểm tra được giao dịch. Hãy thử lại.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _openPayos(BusinessWalletCheckout checkout) async {
    if (_expired) {
      setState(() {});
      return;
    }
    try {
      if (await launchUrl(checkout.url, webOnlyWindowName: '_blank')) return;
    } catch (_) {
      // Keep the existing link available for another attempt.
    }
    if (mounted)
      setState(() => _error = 'Chưa mở được trang payOS. Hãy thử lại.');
  }

  void _newTopup() {
    _watch?.cancel();
    widget.onCheckout(null);
    setState(() {
      _checkout = null;
      _error = null;
    });
    unawaited(_loadLimits());
  }

  @override
  Widget build(BuildContext context) {
    final limits = _limits;
    final checkout = _checkout;
    return PopScope(
      canPop: !_creating,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Nạp ví qua payOS'),
        content: SizedBox(
          width: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (checkout != null) ...[
                Text(
                  businessCurrency(checkout.amount),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text('Mã giao dịch ${checkout.reference}'),
                const SizedBox(height: 14),
                Text(
                  _credited
                      ? 'Đã ghi có vào ví doanh nghiệp.'
                      : _expired
                      ? 'Liên kết đã hết hạn. Nếu đã chuyển khoản, hãy kiểm tra lại giao dịch.'
                      : 'Quét mã QR trên trang payOS. Số dư sẽ cập nhật sau khi tiền được xác nhận.',
                ),
              ] else if (_loading)
                const LinearProgressIndicator()
              else if (limits != null) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final amount in [100000, 200000, 500000])
                      if (amount >= limits.minimum && amount <= limits.maximum)
                        ChoiceChip(
                          label: Text(businessCurrency(amount)),
                          selected: _value == amount,
                          onSelected: _creating
                              ? null
                              : (_) => setState(
                                  () => _amount.text = formatVndDigits(amount),
                                ),
                        ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('business-topup-amount'),
                  controller: _amount,
                  readOnly: _creating,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Số tiền nạp',
                    suffixText: 'đ',
                    helperText:
                        '${businessCurrency(limits.minimum)} – ${businessCurrency(limits.maximum)} mỗi lần',
                    helperMaxLines: 2,
                  ),
                ),
              ],
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _creating ? null : () => Navigator.of(context).pop(),
            child: Text(checkout == null ? 'Hủy' : 'Đóng'),
          ),
          if (checkout == null && !_loading && limits == null)
            TextButton(onPressed: _loadLimits, child: const Text('Thử lại'))
          else if (checkout != null && !_credited) ...[
            TextButton(
              onPressed: _checking ? null : () => _check(manual: true),
              child: const Text('Kiểm tra giao dịch'),
            ),
            FilledButton(
              onPressed: _expired ? _newTopup : () => _openPayos(checkout),
              child: Text(_expired ? 'Tạo link mới' : 'Mở trang thanh toán'),
            ),
          ] else if (checkout == null && limits != null)
            FilledButton(
              onPressed:
                  _creating ||
                      _value < limits.minimum ||
                      _value > limits.maximum
                  ? null
                  : _create,
              child: Text(
                _creating ? 'Đang tạo liên kết…' : 'Tiếp tục với payOS',
              ),
            ),
        ],
      ),
    );
  }
}
