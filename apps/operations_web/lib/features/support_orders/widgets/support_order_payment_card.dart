import 'package:flutter/cupertino.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../utils/support_order_information_strings.dart';
import '../utils/support_order_ui.dart';
import 'support_order_information_components.dart';

class SupportOrderPaymentCard extends StatelessWidget {
  const SupportOrderPaymentCard({
    required this.order,
    this.collapsible = false,
    this.initiallyExpanded = false,
    super.key,
  });
  final RiskOrderSummary order;
  final bool collapsible;
  final bool initiallyExpanded;

  String? _money(int? value) => value == null ? null : formatVnd(value);

  @override
  Widget build(BuildContext context) => SupportOrderInfoSection(
    title: SupportOrderInformationStrings.payment,
    icon: CupertinoIcons.creditcard,
    collapsible: collapsible,
    initiallyExpanded: initiallyExpanded,
    child: SupportOrderInfoFacts(
      children: [
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.total,
          value: _money(order.totalPrice),
          highlight: true,
          mono: true,
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.paymentStatus,
          value: SupportOrderUi.paymentStatusLabel(order.paymentStatus),
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.goodsValue,
          value: _money(order.goodsValue),
          mono: true,
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.cod,
          value: _money(order.codCollectionAmount),
          mono: true,
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.fee,
          value: formatVnd(order.deliveryFee),
          mono: true,
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.payer,
          value: SupportOrderUi.feePayerLabel(order.deliveryFeePayer),
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.method,
          value: SupportOrderUi.paymentLabel(order.paymentMethod),
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.receiverCollection,
          value: _money(order.receiverCollectionAmount),
          mono: true,
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.driverAdvance,
          value: _money(order.driverAdvanceAmount),
          mono: true,
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.earning,
          value: _money(order.driverNetEarning),
          mono: true,
        ),
      ],
    ),
  );
}
