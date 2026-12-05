import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_orders/utils/support_order_ui.dart';
import '../data/delivery_coupon_repository.dart';
import '../delivery_coupon_strings.dart';

class DeliveryCouponForm extends StatefulWidget {
  const DeliveryCouponForm({super.key, required this.repository, this.coupon});

  final DeliveryCouponRepository repository;
  final DeliveryCoupon? coupon;

  @override
  State<DeliveryCouponForm> createState() => _DeliveryCouponFormState();
}

class _DeliveryCouponFormState extends State<DeliveryCouponForm> {
  final _form = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.coupon?.code);
  late final _minimum = TextEditingController(
    text: widget.coupon?.minimum.toString() ?? '20000',
  );
  late final _value = TextEditingController(
    text: widget.coupon?.value.toString() ?? '5000',
  );
  late final _maximum = TextEditingController(
    text: widget.coupon?.maximum?.toString(),
  );
  late final _total = TextEditingController(
    text: widget.coupon?.total.toString() ?? '100',
  );
  late final _perCustomer = TextEditingController(
    text: widget.coupon?.perCustomer.toString() ?? '1',
  );
  late final _preview = TextEditingController(text: _minimum.text);
  late DateTime _starts = widget.coupon?.starts ?? DateTime.now().toUtc();
  late DateTime _ends =
      widget.coupon?.ends ?? _starts.add(const Duration(days: 7));
  late String _type = widget.coupon?.type ?? 'fixed';
  late String _audience = widget.coupon?.audience ?? 'all';
  String? _error;
  bool _saving = false;

  int _number(TextEditingController controller) =>
      int.tryParse(controller.text) ?? 0;

  @override
  void dispose() {
    for (final controller in [
      _code,
      _minimum,
      _value,
      _maximum,
      _total,
      _perCustomer,
      _preview,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _chooseTime(bool start) async {
    final selected = VietnamTime.toWallClock(start ? _starts : _ends);
    final now = VietnamTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(
        selected.year < now.year - 1 ? selected.year : now.year - 1,
      ),
      lastDate: DateTime(
        selected.year > now.year + 5 ? selected.year : now.year + 5,
        12,
        31,
      ),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selected),
    );
    if (time == null || !mounted) return;
    final timestamp = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).subtract(VietnamTime.utcOffset);
    setState(() {
      if (start) {
        _starts = timestamp;
      } else {
        _ends = timestamp;
      }
    });
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (!_ends.isAfter(_starts)) {
      setState(() => _error = DeliveryCouponStrings.badDates);
      return;
    }
    if (_number(_perCustomer) > _number(_total)) {
      setState(() => _error = DeliveryCouponStrings.exceedsTotal);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final form = <String, dynamic>{
        'p_code': _code.text.trim().toUpperCase(),
        'p_discount_type': _type,
        'p_discount_value': _number(_value),
        'p_maximum_discount': _type == 'percent' ? _number(_maximum) : null,
        'p_minimum_delivery_fee': _number(_minimum),
        'p_audience': _audience,
        'p_starts_at': _starts.toIso8601String(),
        'p_ends_at': _ends.toIso8601String(),
        'p_total_limit': _number(_total),
        'p_per_customer_limit': _number(_perCustomer),
      };
      if (widget.coupon case final coupon?) {
        await widget.repository.update(coupon, form);
      } else {
        await widget.repository.create(form);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = deliveryCouponErrorMessage(
            error,
            fallback: DeliveryCouponStrings.saveFailed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _numeric(
    String label,
    TextEditingController controller, {
    int min = 1,
    int max = 10000000,
  }) => TextFormField(
    controller: controller,
    enabled: !_saving,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() {}),
    validator: (value) {
      final number = int.tryParse(value ?? '');
      return number == null || number < min || number > max
          ? DeliveryCouponStrings.invalidNumber
          : null;
    },
  );

  Widget _options(
    String label,
    String selected,
    Map<String, String> options,
    ValueChanged<String> changed,
  ) => DropdownButtonFormField<String>(
    initialValue: selected,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final option in options.entries)
        DropdownMenuItem(value: option.key, child: Text(option.value)),
    ],
    onChanged: _saving
        ? null
        : (value) {
            if (value != null) setState(() => changed(value));
          },
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.coupon != null;
    final fee = _number(_preview);
    final value = _number(_value);
    final reduction = fee < _number(_minimum)
        ? 0
        : [
            fee,
            if (_type == 'fixed')
              value
            else ...[
              (fee * value / 100).round(),
              _number(_maximum),
            ],
          ].reduce((left, right) => left < right ? left : right);
    return AlertDialog(
      title: Text(
        editing
            ? DeliveryCouponStrings.editTitle
            : DeliveryCouponStrings.create,
      ),
      scrollable: true,
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              TextFormField(
                controller: _code,
                enabled: !_saving,
                decoration: InputDecoration(
                  labelText: DeliveryCouponStrings.code,
                  hintText: editing ? null : 'GIAO5K',
                ),
                maxLength: 32,
                validator: (value) =>
                    RegExp(
                      r'^[A-Z0-9][A-Z0-9_-]{2,31}$',
                    ).hasMatch((value ?? '').trim().toUpperCase())
                    ? null
                    : DeliveryCouponStrings.invalidCode,
              ),
              _options(DeliveryCouponStrings.type, _type, const {
                'fixed': DeliveryCouponStrings.fixed,
                'percent': DeliveryCouponStrings.percent,
              }, (value) => _type = value),
              _numeric(
                '${DeliveryCouponStrings.amount} (${_type == 'fixed' ? 'đ' : '%'})',
                _value,
                max: _type == 'fixed' ? 10000000 : 100,
              ),
              if (_type == 'percent')
                _numeric(DeliveryCouponStrings.maximum, _maximum),
              _numeric(DeliveryCouponStrings.minimum, _minimum, min: 0),
              _options(
                DeliveryCouponStrings.audience,
                _audience,
                const {
                  'all': DeliveryCouponStrings.everyone,
                  'individual': DeliveryCouponStrings.individual,
                  'business': DeliveryCouponStrings.business,
                },
                (value) => _audience = value,
              ),
              OutlinedButton(
                onPressed: _saving ? null : () => _chooseTime(true),
                child: Text(
                  '${DeliveryCouponStrings.starts} · ${SupportOrderUi.formatDateTime(_starts)}',
                ),
              ),
              OutlinedButton(
                onPressed: _saving ? null : () => _chooseTime(false),
                child: Text(
                  '${DeliveryCouponStrings.ends} · ${SupportOrderUi.formatDateTime(_ends)}',
                ),
              ),
              _numeric(DeliveryCouponStrings.total, _total, max: 1000000),
              _numeric(
                DeliveryCouponStrings.perCustomer,
                _perCustomer,
                max: 1000000,
              ),
              const Divider(),
              _numeric(DeliveryCouponStrings.previewFee, _preview, min: 0),
              Text('${DeliveryCouponStrings.amount} · ${formatVnd(reduction)}'),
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
          child: const Text(DeliveryCouponStrings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  editing
                      ? DeliveryCouponStrings.save
                      : DeliveryCouponStrings.create,
                ),
        ),
      ],
    );
  }
}
