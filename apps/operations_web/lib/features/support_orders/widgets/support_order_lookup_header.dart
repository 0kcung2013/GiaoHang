import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../support/widgets/support_work_theme.dart';
import '../models/support_order.dart';
import '../utils/support_order_information_strings.dart';
import '../utils/support_order_ui.dart';
import 'support_order_lookup_style.dart';

class OrderLookupHeader extends StatefulWidget {
  const OrderLookupHeader({
    required this.order,
    required this.onClose,
    super.key,
  });

  final SupportOrder order;
  final VoidCallback onClose;

  @override
  State<OrderLookupHeader> createState() => _OrderLookupHeaderState();
}

class _OrderLookupHeaderState extends State<OrderLookupHeader> {
  Timer? _reset;
  String? _feedback;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: widget.order.trackingCode));
      message = SupportOrderInformationStrings.copiedCode;
    } on PlatformException {
      message = SupportOrderInformationStrings.copyFailed;
    }
    if (!mounted) return;
    _reset?.cancel();
    setState(() => _feedback = message);
    _reset = Timer(
      const Duration(seconds: 3),
      () => setState(() => _feedback = null),
    );
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: OrderLookupStyle.navy,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .10),
              borderRadius: SupportWorkRadius.modalBorder,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 23,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 6,
              spacing: 10,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 4,
                  spacing: 5,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: SelectableText(
                            widget.order.trackingCode,
                            style: OrderLookupStyle.number(
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _copy,
                          tooltip: SupportOrderInformationStrings.copyCode,
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: Color(0xFFBED4F2),
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                    OrderStatusLabel(widget.order.status),
                  ],
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _feedback ??
                        '${SupportOrderInformationStrings.updated}  ${SupportOrderUi.formatDateTime(widget.order.updatedAt)}',
                    style: SupportWorkText.sans(
                      fontSize: 12,
                      color: const Color(0xFFCEDDF2),
                    ).copyWith(fontFeatures: SupportWorkText.tabular),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: SupportOrderInformationStrings.close,
            onPressed: widget.onClose,
            icon: const Icon(
              Icons.close_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    ),
  );
}
