import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support_orders/models/support_order.dart';
import '../constants/support_ticket_strings.dart';
import 'support_case_order_tools.dart';
import 'support_work_theme.dart';

typedef SupportWorkOrderSearch =
    Future<SupportOrder?> Function(String trackingCode);

class SupportWorkOrderLookup extends StatefulWidget {
  const SupportWorkOrderLookup({
    required this.search,
    required this.linkedOrder,
    this.prioritizePayment = false,
    this.searchBelowLinked = false,
    super.key,
  });

  final SupportWorkOrderSearch search;
  final Widget linkedOrder;
  final bool prioritizePayment;
  final bool searchBelowLinked;

  @override
  State<SupportWorkOrderLookup> createState() => _SupportWorkOrderLookupState();
}

class _SupportWorkOrderLookupState extends State<SupportWorkOrderLookup>
    with AutomaticKeepAliveClientMixin<SupportWorkOrderLookup> {
  final _code = TextEditingController();
  SupportOrder? _result;
  String? _feedback;
  bool _searching = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> _search() async {
    final code = _code.text
        .trim()
        .replaceFirst(RegExp(r'^#\s*'), '')
        .toUpperCase();
    if (_searching || code.isEmpty) return;

    setState(() {
      _searching = true;
      _result = null;
      _feedback = null;
    });
    try {
      final result = await widget.search(code);
      if (!mounted) return;
      setState(() {
        _result = result;
        if (result == null) _feedback = SupportTicketStrings.lookupOrderMissing;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _feedback = SupportTicketStrings.lookupOrderError);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _clear() {
    _code.clear();
    setState(() {
      _result = null;
      _feedback = null;
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final result = _result;
    final searchBox = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (widget.searchBelowLinked)
            Text(
              'TRA CỨU NHANH VẬN ĐƠN KHÁC',
              style: SupportWorkText.sans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: SupportWorkColors.textMuted,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('support-work-lookup-code'),
                  controller: _code,
                  readOnly: _searching,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  style: SupportWorkText.mono(
                    fontSize: 13,
                    color: SupportWorkColors.text,
                  ),
                  decoration: InputDecoration(
                    hintText: SupportTicketStrings.lookupOrderHint,
                    hintStyle: SupportWorkText.sans(
                      fontSize: 13,
                      color: SupportWorkColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      CupertinoIcons.search,
                      size: 15,
                      color: SupportWorkColors.textMuted,
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 36,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: SupportWorkColors.bgPage,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                      borderSide: BorderSide(color: SupportWorkColors.border),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                      borderSide: BorderSide(color: SupportWorkColors.border),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                      borderSide: BorderSide(
                        color: SupportWorkColors.cyan,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                key: const Key('support-work-lookup-submit'),
                onPressed: _searching ? null : _search,
                style: ButtonStyle(
                  minimumSize: WidgetStateProperty.all(const Size(0, 38)),
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.hovered)) {
                      return SupportWorkColors.panelElevated;
                    }
                    return SupportWorkColors.panel;
                  }),
                  foregroundColor: WidgetStateProperty.all(
                    SupportWorkColors.text,
                  ),
                  side: supportWorkFocusSide(
                    SupportWorkColors.borderStrong,
                    hoverColor: SupportWorkColors.cyanBorder,
                  ),
                  shape: WidgetStateProperty.all(
                    const RoundedRectangleBorder(
                      borderRadius: SupportWorkRadius.controlBorder,
                    ),
                  ),
                  textStyle: WidgetStateProperty.all(
                    SupportWorkText.sans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.text,
                    ),
                  ),
                ),
                child: const Text(SupportTicketStrings.lookupOrderAction),
              ),
            ],
          ),
          if (_searching)
            const LinearProgressIndicator(
              minHeight: 2,
              color: SupportWorkColors.cyan,
              backgroundColor: SupportWorkColors.border,
            ),
          if (_feedback case final message?)
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  color: SupportWorkColors.error,
                ),
              ),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (!widget.searchBelowLinked || result != null) searchBox,
        if (result == null) widget.linkedOrder,
        if (widget.searchBelowLinked && result == null) searchBox,
        if (result != null) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
            decoration: BoxDecoration(
              color: SupportWorkColors.cyanSoft,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.cyanBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  size: 14,
                  color: SupportWorkColors.cyan,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      SupportTicketStrings.lookupOrderResult(
                        result.trackingCode,
                      ),
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.cyan,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: SupportTicketStrings.lookupOrderClear,
                  onPressed: _clear,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    CupertinoIcons.xmark,
                    size: 14,
                    color: SupportWorkColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SupportCaseOrderTools(
            key: ValueKey(result.id),
            order: result.information,
            prioritizePayment: widget.prioritizePayment,
          ),
        ],
      ],
    );
  }
}
